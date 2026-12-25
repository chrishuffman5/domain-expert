# PyMISP Common Operations

PyMISP 3.0.0 (December 2026) targets MISP 3.0 and requires Python 3.11+.

**Create an event:**
```python
from pymisp import MISPEvent

event = MISPEvent()
event.info = "LockBit 3.0 campaign against healthcare"
event.threat_level_id = 1  # High
event.analysis = 1  # Ongoing
event.distribution = 1  # This Community

# Add attribute: add_attribute(type, value, **fields); category defaults from the type
event.add_attribute(
    "ip-dst",
    "198.51.100.42",
    category="Network activity",
    comment="LockBit 3.0 C2 server",
    to_ids=True,
)

# Add tag
event.add_tag("tlp:amber")

result = misp.add_event(event)
```

**Search for events/attributes:**
```python
# Search by attribute value
results = misp.search(
    controller="attributes",       # include_correlations is attribute-search only
    value="198.51.100.42",
    type_attribute="ip-dst",
    to_ids=True,
    include_correlations=True
)

# Search by tag
results = misp.search(tags=["tlp:amber", "ransomware"])

# Get events updated in last 24 hours
from datetime import datetime, timedelta
yesterday = datetime.now() - timedelta(hours=24)
results = misp.search(timestamp=int(yesterday.timestamp()))
```

**Export as STIX:**
```python
stix_bundle = misp.search(return_format="stix2", eventid=1234)
```

**Import STIX:**
```python
misp.upload_stix(path="bundle.json", version="2")
```

**Add object to event:**
```python
from pymisp.tools import FileObject

event = misp.get_event(event_id, pythonify=True)
file_obj = FileObject(filepath="/path/to/malware.exe")
event.add_object(file_obj)
misp.update_event(event)
```
