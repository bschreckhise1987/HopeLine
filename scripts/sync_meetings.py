#!/usr/bin/env python3
"""
HopeLine nationwide meeting sync.
Syncs NA meetings from US BMLT root servers and AA meetings from
configured Meeting Guide JSON feeds into the Supabase `meetings` table.
NA:
    Uses the public BMLT root-server network.
AA:
    Syncs every AA area website listed in the General Service
    Office area directory. Each site is probed for a
    machine-readable meeting feed: a 12-step-meeting-list (TSML)
    WordPress feed or a BMLT endpoint. Most area sites are plain
    brochure pages with no feed; those are reported and skipped.
    Oklahoma (Area 57) keeps its long-standing explicit feed so
    its existing meeting IDs stay stable.
    For areas whose area website publishes no feed, a
    supplementary list of intergroup and central-office sites is
    also probed and synced.
    Alternatively, set AA_FEED_URLS to a comma-separated list of
    Meeting Guide-compatible feed URLs to sync only those feeds.
Usage:
    export SUPABASE_URL="https://your-project.supabase.co"
    export SUPABASE_SERVICE_ROLE_KEY="your-service-role-key"
    # Optional: sync only specific AA feeds:
    export AA_FEED_URLS="https://example.org/meetings.json,https://example2.org/feed"
    python3 sync_meetings.py
The script can safely be re-run because meetings are upserted using
meeting_guide_id.
If any configured source fails, stale-row cleanup is skipped so a
temporary server outage does not cause meetings from that source to
eventually disappear.
"""
import os
import sys
import json
import time
from datetime import datetime, timedelta, timezone
from urllib.parse import urlparse
import requests
# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------
SUPABASE_URL = os.environ.get("SUPABASE_URL", "").rstrip("/")
SUPABASE_SERVICE_ROLE_KEY = os.environ.get(
    "SUPABASE_SERVICE_ROLE_KEY",
    "",
)
if not SUPABASE_URL or not SUPABASE_SERVICE_ROLE_KEY:
    sys.exit(
        "Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY "
        "environment variables first."
    )
# ---------------------------------------------------------------------------
# NA / BMLT configuration
# ---------------------------------------------------------------------------
SERVER_LIST_URL = (
    "https://raw.githubusercontent.com/"
    "bmlt-enabled/aggregator/main/serverList.json"
)
# US root servers from the canonical BMLT server list.
#
# Worldwide servers are intentionally excluded because HopeLine currently
# targets nationwide US coverage.
US_SERVER_IDS = {
    "100",  # Texas, Louisiana, Mississippi, Arkansas
    "101",  # Metro Richmond (VA/DC)
    "102",  # Greater New York
    "103",  # Southern California Region
    "105",  # Greater Philadelphia Region
    "106",  # Ohio Region
    "116",  # NA Hawai'i
    "117",  # San Jose Area
    "119",  # Wisconsin Region
    "120",  # NA New Jersey
    "121",  # Connecticut Region
    "122",  # Volunteer Region (Tennessee)
    "127",  # Michigan NA
    "129",  # NA Minnesota
    "131",  # NA Colorado
    "134",  # New England
    "135",  # Show-Me Region (Missouri)
    "137",  # Southeastern Zonal Forum
    "138",  # NA Kentucky
    "141",  # Plains States Zonal Forum
    "147",  # Greater Illinois Region
    "152",  # Western States Zonal Forum
    "153",  # Tri-State Region
    "154",  # Indiana Region
    "155",  # Montana Region
    "157",  # Chicagoland Region
    "164",  # NA Utah
}
# ---------------------------------------------------------------------------
# AA area website configuration
# ---------------------------------------------------------------------------
# AA areas and their websites, as published in the AA General Service
# Office area directory. For each area the script probes the website
# for a standard machine-readable meeting feed, in this order:
#
#   1. TSML block endpoint       /wp-json/tsml/v1/meetings
#   2. TSML admin-ajax endpoint  /wp-admin/admin-ajax.php?action=meetings
#   3. BMLT TSML endpoint        /client_interface/tsml/?switcher=GetSearchResults
#   4. BMLT JSON endpoint        /client_interface/json/?switcher=GetSearchResults
#
# Most area websites are plain brochure sites with no feed; those are
# reported and skipped, which is expected.
AA_AREA_SITES = [
    ("001", "Alabama/N.W. Florida", "http://www.aaarea1.org"),
    ("002", "Alaska", "http://www.area02alaska.org"),
    ("003", "Arizona", "http://www.area03.org"),
    ("004", "Arkansas", "http://www.arkansasaa.org"),
    ("005", "Southern California", "http://www.area05aa.org"),
    ("006", "Northern Coastal California", "http://www.cnca06.org"),
    ("007", "Northern Interior California", "http://www.cnia.org"),
    ("008", "San Diego/Imperial California", "http://www.area8aa.org"),
    ("009", "Mid-Southern California", "http://www.msca09aa.org"),
    ("010", "Colorado", "http://www.coloradoaa.org"),
    ("011", "Connecticut", "http://www.ct-aa.org"),
    ("012", "Delaware", "http://www.delawareaa.org"),
    ("013", "District Of Columbia", "http://www.area13aa.org"),
    ("014", "North Florida", "http://www.aanorthflorida.org"),
    ("015", "So. Florida/Bahamas/US V.I./Antigua", "http://www.area15aa.org"),
    ("016", "Georgia", "http://www.aageorgia.org"),
    ("017", "Hawaii", "http://www.area17aa.org"),
    ("018", "Idaho", "http://www.idahoarea18aa.org"),
    ("019", "Chicago Illinois", "http://www.chicagoaa.org"),
    ("020", "Northern Illinois", "http://www.aa-nia.org"),
    ("021", "Southern Illinois", "http://area21aa.org"),
    ("022", "Northern Indiana", "http://www.area22indiana.org"),
    ("023", "Southern Indiana", "http://www.area23aa.org"),
    ("024", "Iowa", "http://www.aa-iowa.org"),
    ("025", "Kansas", "https://ks-aa.org"),
    ("026", "Kentucky", "http://www.area26.net"),
    ("027", "Louisiana", "http://www.aa-louisiana.org"),
    ("028", "Maine", "http://www.maineaa.org"),
    ("029", "Maryland", "http://www.marylandaa.org"),
    ("030", "Eastern Massachusetts", "http://www.aaemass.org"),
    ("031", "Western Massachusetts", "http://www.area31aa.org"),
    ("032", "Central Michigan", "http://www.cmia32.org"),
    ("033", "Southeastern Michigan", "http://www.aa-semi.org"),
    ("034", "Western Michigan", "http://area34aa.org"),
    ("035", "Northern Minnesota", "http://www.area35.org"),
    ("036", "Southern Minnesota", "http://www.area36.org"),
    ("037", "Mississippi", "http://www.aa-mississippi.org"),
    ("038", "Eastern Missouri", "http://www.eamo.org"),
    ("039", "Western Missouri", "http://www.wamo-aa.org"),
    ("040", "Montana", "http://www.aa-montana.org"),
    ("041", "Nebraska", "http://www.area41.org"),
    ("042", "Nevada", "http://www.nevadaarea42.org"),
    ("043", "New Hampshire", "http://www.nhaa.net"),
    ("044", "Northern New Jersey", "http://www.nnjaa.org"),
    ("045", "Southern New Jersey", "http://www.snjaa.org"),
    ("046", "New Mexico", "http://www.nm-aa.org"),
    ("047", "Central New York", "http://www.aacny.org"),
    ("048", "NENY Area Association", "https://nenyaa.org"),
    ("049", "Southeast New York", "https://aaseny.org"),
    ("050", "Western New York", "http://www.area50wny.org"),
    ("051", "North Carolina", "http://www.aanorthcarolina.org"),
    ("052", "North Dakota", "http://www.aanorthdakota.org"),
    ("053", "Central & Southeast Ohio", "http://www.area53aa.org"),
    ("054", "Northeast Ohio", "http://www.area54.org"),
    ("055", "Northwest Ohio", "http://www.area55aa.org"),
    ("056", "Southwest Ohio", "http://www.aaarea56.org"),
    ("057", "Oklahoma", "http://www.aaoklahoma.org"),
    ("058", "Oregon", "http://www.aa-oregon.org"),
    ("059", "Eastern Pennsylvania", "https://area59aa.org"),
    ("060", "Western Pennsylvania", "http://www.wpaarea60.org"),
    ("061", "Rhode Island", "https://aainri.com"),
    ("062", "South Carolina", "http://www.area62.org"),
    ("063", "South Dakota", "http://www.area63aa.org"),
    ("064", "Tennessee", "http://www.area64assembly.org"),
    ("065", "Northeast Texas", "http://www.neta65.org"),
    ("066", "Northwest Texas", "http://www.nwta66.org"),
    ("067", "Southeast Texas", "http://www.aa-seta.org"),
    ("068", "Southwest Texas", "http://www.aa-swta.org"),
    ("069", "Utah", "http://www.aaofutah.org"),
    ("070", "Vermont", "http://www.aavt.org"),
    ("071", "Virginia", "http://www.aavirginia.org"),
    ("072", "Western Washington Area", "http://www.area72aa.org"),
    ("073", "West Virginia", "http://www.aawv.org"),
    ("074", "N. Wisc./Upper Peninsula Mi.", "http://www.area74.org"),
    ("075", "Southern Wisconsin", "http://www.area75.org"),
    ("076", "Wyoming", "https://www.wyomingaa.org"),
    ("077", "Puerto Rico", "http://www.pr-area77.org"),
    ("092", "Washington State East", "http://www.area92aa.org"),
    ("093", "Central California", "http://www.area93.org"),
]
# The Oklahoma City Intergroup feed (aaoklahoma.org, Area 57) has been
# synced since the first version of this script. It is kept as an
# explicit override so its existing meeting_guide_id values stay
# stable instead of being re-keyed under a new area-based ID.
OKLAHOMA_AREA_NUMBER = "057"
OKLAHOMA_FEED_URL = (
    "https://aaoklahoma.org/wp-admin/"
    "admin-ajax.php?action=meetings"
)
# Supplementary intergroup and central-office feeds for areas whose
# area website publishes no machine-readable feed. Probed with the
# same endpoint discovery as the area websites.
#
# Sources whose region is already covered by a working area feed
# (Tidewater VA, Western Kansas, St. Louis MO, Bowling Green KY)
# are intentionally excluded to avoid duplicate meetings; they are
# documented in the AA Intergroup Feed Directory if coverage changes.
AA_INTERGROUP_FEEDS = [
    ("003", "Mesa AZ", "http://aamesaaz.org"),
    ("004", "Arkansas Central Office", "http://arkansascentraloffice.org"),
    ("015", "Miami FL", "https://miamiaa.org"),
    ("017", "West Hawaii", "http://www.westhawaiiaa.org"),
    ("019", "Chicago IL (CBIAA)", "http://www.cbiaa.org"),
    ("023", "Indianapolis IN", "https://indyaa.org"),
    ("028", "Maine Central Service", "http://csoaamaine.org"),
    ("033", "Grand Rapids MI", "https://grandrapidsaa.org"),
    ("035", "Minneapolis Intergroup", "http://aaminneapolis.org"),
    ("043", "District 43 (New Hampshire)", "http://www.district43.com"),
    ("049", "New York Intergroup", "https://meetings.nyintergroup.org"),
    ("053", "Central Ohio Group Fellowship", "https://aacentralohio.org"),
    ("056", "Cincinnati OH", "https://aacincinnati.org"),
]
# Set AA_FEED_URLS as a comma-separated environment variable to sync
# only a specific list of Meeting Guide feeds instead of probing the
# area websites:
#
# export AA_FEED_URLS="https://example.org/feed.json,https://example2.org/feed"
#
# Each URL should return a Meeting Guide-compatible JSON array.
AA_FEED_URLS = [
    url.strip()
    for url in os.environ.get(
        "AA_FEED_URLS",
        "",
    ).split(",")
    if url.strip()
]
AA_FEED_ENDPOINTS = [
    ("/wp-json/tsml/v1/meetings", "meeting_guide"),
    ("/wp-admin/admin-ajax.php?action=meetings", "meeting_guide"),
    ("/client_interface/tsml/?switcher=GetSearchResults", "bmlt"),
    ("/client_interface/json/?switcher=GetSearchResults", "bmlt"),
]
# ---------------------------------------------------------------------------
# General configuration
# ---------------------------------------------------------------------------
BATCH_SIZE = 500
STALE_AFTER_DAYS = 45
RETRY_PAUSE_SECONDS = 8
REQUEST_HEADERS = {
    "User-Agent": (
        "HopeLine-Meeting-Sync/2.0 "
        "(student capstone project)"
    ),
}
WEEKDAYS = [
    "Sunday",
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
]
# ---------------------------------------------------------------------------
# General helpers
# ---------------------------------------------------------------------------
def _hhmm(value):
    """
    Convert a meeting time to HH:MM.
    Examples:
        '19:30:00' -> '19:30'
        '19:30'    -> '19:30'
    """
    if not value:
        return None
    value = str(value)
    parts = value.split(":")
    if len(parts) >= 2:
        return ":".join(parts[:2])
    return value
def _end_time(start_time, duration):
    """
    Calculate an end time from a starting time and duration.
    Example:
        '19:30' + '01:15:00' -> '20:45'
    """
    if not start_time or not duration:
        return None
    try:
        h, m = (
            int(x)
            for x in str(start_time).split(":")[:2]
        )
        dh, dm = (
            int(x)
            for x in str(duration).split(":")[:2]
        )
        total = (
            h * 60
            + m
            + dh * 60
            + dm
        ) % (24 * 60)
        return (
            f"{total // 60:02d}:"
            f"{total % 60:02d}"
        )
    except (ValueError, TypeError, ZeroDivisionError):
        return None
def _get_json(url):
    """
    GET JSON from a URL.
    Retries once if the server returns something other than JSON,
    which can happen with temporary bot-protection or outage pages.
    """
    last_error = None
    for attempt in (1, 2):
        try:
            resp = requests.get(
                url,
                timeout=120,
                headers=REQUEST_HEADERS,
            )
            resp.raise_for_status()
            try:
                data = resp.json()
            except ValueError as exc:
                last_error = RuntimeError(
                    "server returned a non-JSON response"
                )
                if attempt == 1:
                    time.sleep(RETRY_PAUSE_SECONDS)
                    continue
                raise last_error from exc
            return data
        except requests.RequestException as exc:
            last_error = exc
            if attempt == 1:
                time.sleep(RETRY_PAUSE_SECONDS)
                continue
    raise RuntimeError(
        f"unable to retrieve JSON: {last_error}"
    )
def _safe_source_id(value):
    """
    Create a stable identifier suitable for use inside meeting IDs.
    """
    try:
        parsed = urlparse(value)
        source = (
            parsed.netloc
            + parsed.path
        )
        if not source:
            source = value
    except (TypeError, ValueError):
        source = str(value)
    cleaned = []
    for char in source.lower():
        if char.isalnum():
            cleaned.append(char)
        elif cleaned and cleaned[-1] != "-":
            cleaned.append("-")
    return "".join(cleaned).strip("-")[:100]
def _num(value):
    """
    Convert a value to float when possible.
    """
    try:
        if value in (None, ""):
            return None
        return float(value)
    except (TypeError, ValueError):
        return None
def _meeting_days(value):
    """
    Normalize a Meeting Guide day value into a list.
    Supports either:
        2
    or:
        [2, 4]
    """
    if isinstance(value, list):
        values = value
    else:
        values = [value]
    days = []
    for item in values:
        try:
            day = int(item)
        except (TypeError, ValueError):
            continue
        if 0 <= day <= 6:
            days.append(day)
    return days
def _coordinates(meeting):
    """
    Read meeting coordinates from common Meeting Guide representations.
    """
    latitude = None
    longitude = None
    coordinates = meeting.get("coordinates")
    if isinstance(coordinates, str) and "," in coordinates:
        try:
            lat_text, lng_text = coordinates.split(",", 1)
            latitude = float(lat_text.strip())
            longitude = float(lng_text.strip())
        except (TypeError, ValueError):
            latitude = None
            longitude = None
    if latitude is None:
        latitude = _num(meeting.get("latitude"))
    if longitude is None:
        longitude = _num(meeting.get("longitude"))
    return latitude, longitude
def _address_parts(meeting):
    """
    Read address fields from an AA meeting record.
    Meeting Guide records provide separate address/city/state/
    postal_code fields. TSML records (like the Oklahoma City
    Intergroup feed) only provide formatted_address, so it is
    parsed into its parts when the separate fields are missing.
    """
    address = meeting.get("address")
    city = meeting.get("city")
    state = meeting.get("state")
    postal_code = meeting.get("postal_code")
    country = meeting.get("country")
    formatted = meeting.get("formatted_address")
    if city is None and formatted:
        parts = [
            part.strip()
            for part in str(formatted).split(",")
        ]
        # 'Street, City, ST ZIP, USA' carries a street address.
        if len(parts) >= 4:
            address = address or parts[0]
            city = parts[1]
            tokens = parts[2].split()
            if tokens:
                state = state or tokens[0]
                if len(tokens) > 1:
                    postal_code = (
                        postal_code
                        or tokens[-1]
                    )
            country = (
                country
                or parts[-1]
            )
        # 'City, ST, USA' has no street (common for online
        # meetings, which geocode to the city center).
        elif len(parts) == 3:
            city = parts[0]
            tokens = parts[1].split()
            if tokens:
                state = state or tokens[0]
                if len(tokens) > 1:
                    postal_code = (
                        postal_code
                        or tokens[-1]
                    )
            country = (
                country
                or parts[2]
            )
        # 'City, ST' is the minimum usable form.
        elif len(parts) == 2:
            city = parts[0]
            tokens = parts[1].split()
            if tokens:
                state = state or tokens[0]
    if country in (None, "", "USA"):
        country = "US"
    return address, city, state, postal_code, country
# ---------------------------------------------------------------------------
# Fetch NA BMLT servers
# ---------------------------------------------------------------------------
def fetch_us_servers():
    """
    Fetch the BMLT server list and return only configured US servers.
    """
    resp = requests.get(
        SERVER_LIST_URL,
        timeout=30,
        headers=REQUEST_HEADERS,
    )
    resp.raise_for_status()
    servers = resp.json()
    return [
        server
        for server in servers
        if str(server.get("id", "")) in US_SERVER_IDS
    ]
# ---------------------------------------------------------------------------
# Fetch NA meetings
# ---------------------------------------------------------------------------
def fetch_na_meetings(root_url):
    """
    Fetch meetings from one BMLT root server.
    Tries the Meeting Guide/TSML endpoint first and falls back to the
    standard BMLT JSON endpoint.
    """
    base = root_url.rstrip("/")
    try:
        data = _get_json(
            base
            + "/client_interface/tsml/"
            + "?switcher=GetSearchResults"
        )
        if isinstance(data, list):
            return data, "tsml"
    except Exception:
        pass
    data = _get_json(
        base
        + "/client_interface/json/"
        + "?switcher=GetSearchResults"
    )
    if not isinstance(data, list):
        raise RuntimeError(
            "BMLT endpoint did not return a JSON array"
        )
    return data, "bmlt"
# ---------------------------------------------------------------------------
# Transform NA meeting
# ---------------------------------------------------------------------------
def na_to_row(meeting, server_id, fmt, meeting_type="NA"):
    """
    Map one NA meeting to a Supabase row.
    """
    # -----------------------------------------------------------------------
    # BMLT Meeting Guide / TSML format
    # -----------------------------------------------------------------------
    if fmt == "tsml":
        latitude, longitude = _coordinates(meeting)
        days = _meeting_days(meeting.get("day"))
        day = days[0] if days else None
        slug = str(meeting.get("slug") or "")
        meeting_id = ""
        if slug:
            meeting_id = slug.rsplit("-", 1)[-1]
        if not meeting_id:
            return None
        conference_url = (
            meeting.get("conference_url")
            or meeting.get("virtual_meeting_link")
        )
        types = meeting.get("types") or []
        if isinstance(types, list):
            types_value = ",".join(
                str(item)
                for item in types
            )
        else:
            types_value = str(types)
        return {
            "meeting_guide_id": (
                f"{meeting_type.lower()}-{server_id}-{meeting_id}"
            ),
            "name": meeting.get("name"),
            "address": meeting.get("address"),
            "city": meeting.get("city"),
            "state": meeting.get("state"),
            "postal_code": meeting.get("postal_code"),
            "country": meeting.get("country"),
            "latitude": latitude,
            "longitude": longitude,
            "meeting_type": meeting_type,
            "meeting_day": (
                WEEKDAYS[day]
                if day is not None
                else None
            ),
            "meeting_time": _hhmm(
                meeting.get("time")
            ),
            "end_time": _hhmm(
                meeting.get("end_time")
            ),
            "types": types_value,
            "is_online": bool(conference_url),
            "online_url": conference_url,
            "last_updated": (
                datetime.now(timezone.utc).isoformat()
            ),
        }
    # -----------------------------------------------------------------------
    # Standard BMLT JSON format
    # -----------------------------------------------------------------------
    meeting_id = meeting.get("id_bigint")
    if meeting_id in (None, ""):
        return None
    try:
        weekday = int(
            meeting.get("weekday_tinyint", 0)
        )
        day_index = (
            weekday - 1
            if 1 <= weekday <= 7
            else None
        )
    except (TypeError, ValueError):
        day_index = None
    start = _hhmm(
        meeting.get("start_time")
    )
    virtual_link = meeting.get(
        "virtual_meeting_link"
    )
    venue_type = str(
        meeting.get("venue_type") or ""
    )
    return {
        "meeting_guide_id": (
            f"{meeting_type.lower()}-{server_id}-{meeting_id}"
        ),
        "name": meeting.get("meeting_name"),
        "address": meeting.get(
            "location_street"
        ),
        "city": meeting.get(
            "location_municipality"
        ),
        "state": meeting.get(
            "location_province"
        ),
        "postal_code": meeting.get(
            "location_postal_code_1"
        ),
        "country": meeting.get(
            "location_nation"
        ),
        "latitude": _num(
            meeting.get("latitude")
        ),
        "longitude": _num(
            meeting.get("longitude")
        ),
        "meeting_type": meeting_type,
        "meeting_day": (
            WEEKDAYS[day_index]
            if day_index is not None
            else None
        ),
        "meeting_time": start,
        "end_time": _end_time(
            start,
            meeting.get("duration_time"),
        ),
        "types": meeting.get("formats"),
        "is_online": (
            bool(virtual_link)
            or venue_type in ("2", "3")
        ),
        "online_url": (
            virtual_link or None
        ),
        "last_updated": (
            datetime.now(timezone.utc).isoformat()
        ),
    }
# ---------------------------------------------------------------------------
# Fetch AA Meeting Guide feed
# ---------------------------------------------------------------------------
def fetch_aa_feed(feed_url):
    """
    Fetch one AA Meeting Guide-compatible JSON feed.
    """
    data = _get_json(feed_url)
    if not isinstance(data, list):
        raise RuntimeError(
            "AA feed did not return a JSON array"
        )
    return data
# ---------------------------------------------------------------------------
# Transform AA meeting
# ---------------------------------------------------------------------------
def discover_aa_feed(site_url):
    """
    Probe an AA area website for a machine-readable meeting feed.
    Tries the standard TSML and BMLT endpoints in order and returns
    (meetings, kind) for the first endpoint that returns a usable
    JSON list. Returns (None, None) when the site has no feed.
    """
    base = site_url.rstrip("/")
    for endpoint, kind in AA_FEED_ENDPOINTS:
        try:
            resp = requests.get(
                base + endpoint,
                timeout=20,
                headers=REQUEST_HEADERS,
            )
        except requests.RequestException:
            continue
        if resp.status_code != 200:
            continue
        try:
            data = resp.json()
        except ValueError:
            continue
        # Newer TSML block endpoints wrap the list in an object.
        if isinstance(data, dict):
            data = data.get("meetings")
        if (
            isinstance(data, list)
            and data
            and isinstance(data[0], dict)
        ):
            return data, kind
    return None, None
# ---------------------------------------------------------------------------
# Transform AA meeting
# ---------------------------------------------------------------------------
def aa_to_rows(meeting, feed_id):
    """
    Convert one AA Meeting Guide meeting to Supabase rows.
    Meeting Guide data can represent a meeting as occurring on one or
    more days. Multiple-day records are expanded into separate rows.
    Handles both Meeting Guide feeds and TSML feeds (such as the
    default Oklahoma City Intergroup feed), including their
    attendance_option and inactive flags.
    """
    # TSML feeds mark discontinued meetings as inactive.
    if meeting.get("attendance_option") == "inactive":
        return []
    name = meeting.get("name")
    slug = meeting.get("slug")
    if not name or slug in (None, ""):
        return []
    slug = str(slug)
    latitude, longitude = _coordinates(meeting)
    types = meeting.get("types") or []
    if isinstance(types, list):
        types_value = ",".join(
            str(item)
            for item in types
        )
    else:
        types_value = str(types)
    conference_url = (
        meeting.get("conference_url")
        or meeting.get("virtual_meeting_link")
    )
    # TSML records flag online meetings through attendance_option
    # ('online' or 'hybrid'); Meeting Guide records only carry the
    # conference link.
    attendance_option = str(
        meeting.get("attendance_option") or ""
    )
    is_online = bool(
        conference_url
        or attendance_option in (
            "online",
            "hybrid",
        )
    )
    (
        address,
        city,
        state,
        postal_code,
        country,
    ) = _address_parts(meeting)
    days = _meeting_days(
        meeting.get("day")
    )
    # Preserve meetings even when day information is unavailable.
    if not days:
        days = [None]
    rows = []
    for day in days:
        if day is None:
            day_suffix = "unknown"
            meeting_day = None
        else:
            day_suffix = str(day)
            meeting_day = WEEKDAYS[day]
        meeting_guide_id = (
            f"aa-{feed_id}-{slug}-{day_suffix}"
        )
        rows.append({
            "meeting_guide_id": meeting_guide_id,
            "name": name,
            "address": address,
            "city": city,
            "state": state,
            "postal_code": (
                postal_code
            ),
            "country": country,
            "latitude": latitude,
            "longitude": longitude,
            "meeting_type": "AA",
            "meeting_day": meeting_day,
            "meeting_time": _hhmm(
                meeting.get("time")
            ),
            "end_time": _hhmm(
                meeting.get("end_time")
            ),
            "types": types_value,
            "is_online": (
                is_online
            ),
            "online_url": (
                conference_url or None
            ),
            "last_updated": (
                datetime.now(timezone.utc).isoformat()
            ),
        })
    return rows
# ---------------------------------------------------------------------------
# Supabase
# ---------------------------------------------------------------------------
def supabase_headers():
    """
    Headers required for Supabase REST requests.
    """
    return {
        "apikey": SUPABASE_SERVICE_ROLE_KEY,
        "Authorization": (
            f"Bearer {SUPABASE_SERVICE_ROLE_KEY}"
        ),
        "Content-Type": "application/json",
    }
def upsert_rows(rows):
    """
    Upsert meeting rows in batches, keyed on meeting_guide_id.
    """
    inserted = 0
    for start in range(
        0,
        len(rows),
        BATCH_SIZE,
    ):
        batch = rows[
            start:start + BATCH_SIZE
        ]
        resp = requests.post(
            (
                f"{SUPABASE_URL}"
                "/rest/v1/meetings"
                "?on_conflict=meeting_guide_id"
            ),
            headers={
                **supabase_headers(),
                "Prefer": (
                    "resolution=merge-duplicates"
                ),
            },
            json=batch,
            timeout=120,
        )
        if resp.status_code not in (200, 201):
            print(
                "    Upsert failed "
                f"({resp.status_code}): "
                f"{resp.text[:300]}"
            )
        else:
            inserted += len(batch)
    return inserted
def delete_stale_rows():
    """
    Remove meetings that have not been refreshed within the stale
    threshold.
    This function should only be called when all configured sources
    completed successfully.
    """
    # The '+' in '+00:00' is read as a space inside a URL
    # query string, which Postgres rejects. 'Z' notation
    # says the same thing (UTC) and is URL-safe.
    cutoff = (
        datetime.now(timezone.utc)
        - timedelta(days=STALE_AFTER_DAYS)
    ).isoformat().replace(
        "+00:00",
        "Z",
    )
    resp = requests.delete(
        (
            f"{SUPABASE_URL}"
            "/rest/v1/meetings"
            f"?last_updated=lt.{cutoff}"
        ),
        headers={
            **supabase_headers(),
            "Prefer": "return=representation",
        },
        timeout=120,
    )
    if not resp.ok:
        print(
            "  Stale-row cleanup failed "
            f"({resp.status_code}): "
            f"{resp.text[:300]}"
        )
        return 0
    try:
        result = resp.json()
        if isinstance(result, list):
            return len(result)
    except ValueError:
        pass
    return 0
# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main():
    all_rows = []
    failed_sources = []
    na_count = 0
    aa_count = 0
    # -----------------------------------------------------------------------
    # NA
    # -----------------------------------------------------------------------
    print("=" * 65)
    print("HopeLine Nationwide Meeting Sync")
    print("=" * 65)
    print("\nFetching US BMLT root server list...")
    try:
        servers = fetch_us_servers()
    except Exception as exc:
        servers = []
        failed_sources.append(
            "BMLT server list"
        )
        print(
            f"  BMLT server list FAILED ({exc})"
        )
    print(
        f"  {len(servers)} US servers found."
    )
    if servers:
        print("\nFetching NA meetings...\n")
    for server in servers:
        name = server.get("name", "?")
        server_id = str(
            server.get("id", "")
        )
        url = server.get("url", "")
        try:
            meetings, fmt = fetch_na_meetings(
                url
            )
            rows = []
            for meeting in meetings:
                if not isinstance(meeting, dict):
                    continue
                if not (
                    meeting.get("name")
                    or meeting.get("meeting_name")
                ):
                    continue
                row = na_to_row(
                    meeting,
                    server_id,
                    fmt,
                )
                if (
                    row
                    and row.get("meeting_guide_id")
                ):
                    rows.append(row)
            all_rows.extend(rows)
            na_count += len(rows)
            print(
                f"  {name:<45} "
                f"{len(rows):>5} meetings "
                f"({fmt})"
            )
        except Exception as exc:
            failed_sources.append(
                f"NA: {name}"
            )
            print(
                f"  {name:<45} "
                f"FAILED ({exc})"
            )
        time.sleep(1)
    # -----------------------------------------------------------------------
    # AA
    # -----------------------------------------------------------------------
    no_feed_areas = []
    if AA_FEED_URLS:
        print("\nFetching AA Meeting Guide feeds...\n")
        for index, feed_url in enumerate(
            AA_FEED_URLS,
            start=1,
        ):
            feed_id = _safe_source_id(
                feed_url
            )
            if not feed_id:
                feed_id = f"feed-{index}"
            try:
                meetings = fetch_aa_feed(
                    feed_url
                )
                rows = []
                for meeting in meetings:
                    if not isinstance(meeting, dict):
                        continue
                    meeting_rows = aa_to_rows(
                        meeting,
                        feed_id,
                    )
                    rows.extend(
                        meeting_rows
                    )
                all_rows.extend(rows)
                aa_count += len(rows)
                print(
                    f"  AA feed {index:<3} "
                    f"{len(rows):>5} meetings"
                )
                print(
                    f"      {feed_url}"
                )
            except Exception as exc:
                failed_sources.append(
                    f"AA: {feed_url}"
                )
                print(
                    f"  AA feed {index:<3} "
                    f"FAILED ({exc})"
                )
            time.sleep(1)
    else:
        print(
            "\nSyncing AA meetings from "
            "area websites...\n"
        )
        for (
            area_num,
            area_name,
            site_url,
        ) in AA_AREA_SITES:
            label = (
                f"Area {area_num} {area_name}"
            )
            try:
                if (
                    area_num
                    == OKLAHOMA_AREA_NUMBER
                ):
                    meetings = fetch_aa_feed(
                        OKLAHOMA_FEED_URL
                    )
                    kind = "meeting_guide"
                    feed_id = _safe_source_id(
                        OKLAHOMA_FEED_URL
                    )
                else:
                    (
                        meetings,
                        kind,
                    ) = discover_aa_feed(
                        site_url
                    )
                    if meetings is None:
                        no_feed_areas.append(
                            label
                        )
                        print(
                            f"  {label:<50} "
                            "no feed found"
                        )
                        time.sleep(0.5)
                        continue
                    feed_id = (
                        f"area-{area_num}"
                    )
                rows = []
                for meeting in meetings:
                    if not isinstance(meeting, dict):
                        continue
                    if not (
                        meeting.get("name")
                        or meeting.get(
                            "meeting_name"
                        )
                    ):
                        continue
                    if kind == "bmlt":
                        row = na_to_row(
                            meeting,
                            area_num,
                            "bmlt",
                            "AA",
                        )
                        if (
                            row
                            and row.get(
                                "meeting_guide_id"
                            )
                        ):
                            rows.append(row)
                    else:
                        rows.extend(
                            aa_to_rows(
                                meeting,
                                feed_id,
                            )
                        )
                all_rows.extend(rows)
                aa_count += len(rows)
                print(
                    f"  {label:<50} "
                    f"{len(rows):>5} meetings "
                    f"({kind})"
                )
            except Exception as exc:
                failed_sources.append(
                    f"AA: {label}"
                )
                print(
                    f"  {label:<50} "
                    f"FAILED ({exc})"
                )
            time.sleep(0.5)
        if no_feed_areas:
            print(
                f"\n  {len(no_feed_areas)} area "
                "website(s) publish no "
                "machine-readable feed."
            )
    # -----------------------------------------------------------------------
    # AA intergroup supplement feeds
    # -----------------------------------------------------------------------
    print(
        "\nFetching AA intergroup "
        "supplement feeds...\n"
    )
    for (
        area_num,
        source_name,
        site_url,
    ) in AA_INTERGROUP_FEEDS:
        label = (
            f"Area {area_num} {source_name}"
        )
        feed_id = (
            f"intergroup-{area_num}"
        )
        try:
            (
                meetings,
                kind,
            ) = discover_aa_feed(
                site_url
            )
            if meetings is None:
                no_feed_areas.append(
                    label
                )
                print(
                    f"  {label:<50} "
                    "no feed found"
                )
                time.sleep(0.5)
                continue
            rows = []
            for meeting in meetings:
                if not isinstance(meeting, dict):
                    continue
                if not (
                    meeting.get("name")
                    or meeting.get(
                        "meeting_name"
                    )
                ):
                    continue
                if kind == "bmlt":
                    row = na_to_row(
                        meeting,
                        area_num,
                        "bmlt",
                        "AA",
                    )
                    if (
                        row
                        and row.get(
                            "meeting_guide_id"
                        )
                    ):
                        rows.append(row)
                else:
                    rows.extend(
                        aa_to_rows(
                            meeting,
                            feed_id,
                        )
                    )
            all_rows.extend(rows)
            aa_count += len(rows)
            print(
                f"  {label:<50} "
                f"{len(rows):>5} meetings "
                f"({kind})"
            )
        except Exception as exc:
            failed_sources.append(
                f"AA: {label}"
            )
            print(
                f"  {label:<50} "
                f"FAILED ({exc})"
            )
        time.sleep(0.5)
    # -----------------------------------------------------------------------
    # Summary
    # -----------------------------------------------------------------------
    print("\n" + "-" * 65)
    print("Fetch summary")
    print("-" * 65)
    print(
        f"  NA meetings: {na_count}"
    )
    print(
        f"  AA meetings: {aa_count}"
    )
    print(
        f"  Total rows:  {len(all_rows)}"
    )
    # -----------------------------------------------------------------------
    # Supabase upsert
    # -----------------------------------------------------------------------
    if all_rows:
        print(
            "\nUpserting meetings into Supabase..."
        )
        count = upsert_rows(
            all_rows
        )
        print(
            f"  {count} rows upserted."
        )
    else:
        print(
            "\nNo meetings were successfully fetched."
        )
        print(
            "Skipping Supabase upsert."
        )
    # -----------------------------------------------------------------------
    # Stale cleanup
    # -----------------------------------------------------------------------
    if failed_sources:
        print(
            "\nSkipping stale-row cleanup because "
            "one or more configured sources failed."
        )
    elif all_rows:
        print(
            "\nRemoving stale rows "
            f"(not seen in {STALE_AFTER_DAYS} days)..."
        )
        removed = delete_stale_rows()
        print(
            f"  {removed} stale rows removed."
        )
    # -----------------------------------------------------------------------
    # Failures
    # -----------------------------------------------------------------------
    if failed_sources:
        print(
            f"\n{len(failed_sources)} "
            "source(s) failed and were skipped:"
        )
        for source in failed_sources:
            print(
                f"  - {source}"
            )
        print(
            "\nRe-run the script later to retry them."
        )
        print(
            "Upserts make re-runs safe."
        )
    print("\nDone.")
if __name__ == "__main__":
    main()
