# The development profile for the iPad copy built on the mini (tools/ipad.sh copy): Scarabocchio's app ID, the one
# development certificate (~/.config/apple/cloud-dev.id) and every enabled iPhone and iPad on Jordan's Apple account,
# from Apple's API through the ios-testflight skill's asc.py. Kept while it still lists every device; made again when
# one is added, or when it has expired. Writes the profile to the path given and prints the team's ID.
#   python3 tools/ipad_profile.py out.mobileprovision
import base64
import os
import sys

sys.path.insert(0, os.path.expanduser("~/.claude/skills/ios-testflight/scripts"))
import asc  # noqa: E402

BUNDLE = "org.jordancox.kidpaint"
NAME = "Scarabocchio, built on the mini"


def main(out):
    cert = open(os.path.expanduser("~/.config/apple/cloud-dev.id")).read().strip()
    s, b = asc.call("GET", "/v1/bundleIds?filter[identifier]=%s&limit=5" % BUNDLE)
    bundle = next(x for x in b["data"] if x["attributes"]["identifier"] == BUNDLE)
    s, d = asc.call("GET", "/v1/devices?filter[platform]=IOS&filter[status]=ENABLED&limit=200")
    devices = sorted(x["id"] for x in d["data"])
    s, p = asc.call("GET", "/v1/profiles?filter[name]=%s&include=devices,certificates&limit[devices]=50&limit=50"
                    % NAME.replace(" ", "%20").replace(",", "%2C"))
    keep = None
    for x in p.get("data", []):
        a, r = x["attributes"], x["relationships"]
        have = sorted(y["id"] for y in r["devices"]["data"])
        certs = [y["id"] for y in r["certificates"]["data"]]
        if a["name"] == NAME and a["profileState"] == "ACTIVE" and have == devices and cert in certs:
            keep = x
    if keep is None:
        for x in p.get("data", []):  # an old one by this name (a device since added, or expired) makes way
            if x["attributes"]["name"] == NAME:
                asc.call("DELETE", "/v1/profiles/" + x["id"])
        s, made = asc.call("POST", "/v1/profiles", {"data": {
            "type": "profiles", "attributes": {"name": NAME, "profileType": "IOS_APP_DEVELOPMENT"},
            "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
                              "certificates": {"data": [{"type": "certificates", "id": cert}]},
                              "devices": {"data": [{"type": "devices", "id": i} for i in devices]}}}})
        if s not in (200, 201):
            sys.exit("Apple refused the profile: %s %s" % (s, made))
        keep = made["data"]
        print("made a new profile, for %d devices" % len(devices), file=sys.stderr)
    open(out, "wb").write(base64.b64decode(keep["attributes"]["profileContent"]))
    print(bundle["attributes"]["seedId"])


if __name__ == "__main__":
    main(sys.argv[1])
