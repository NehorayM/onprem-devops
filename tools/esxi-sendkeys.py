#!/usr/bin/env python3
"""Type text into an ESXi VM console through the vSphere API (PutUsbScanCodes).

Usage: python3 -I tools/esxi-sendkeys.py <esxi-host> <vm-moref-id> "<text>" [--enter]
Example: python3 -I tools/esxi-sendkeys.py 10.1.50.14 1 yes --enter

Asks for the ESXi root password (never stored or printed).
Only talks to the host if its certificate SHA256 matches PINNED_SHA256.
Supports lowercase letters, digits, space, . / - : = , and Enter.
"""
import getpass, hashlib, http.cookiejar, socket, ssl, sys, urllib.request
from xml.sax.saxutils import escape

PINNED_SHA256 = "78d86d336273fea66d3a0f3dc8f5b11aff43da9ac6909ab7288df8e18f0e6b52"  # server5

HID = {**{c: 0x04 + i for i, c in enumerate("abcdefghijklmnopqrstuvwxyz")},
       **{str(d): 0x1E + (d - 1) for d in range(1, 10)}, "0": 0x27,
       "\n": 0x28, " ": 0x2C, "-": 0x2D, "=": 0x2E, ",": 0x36, ".": 0x37, "/": 0x38, ":": None}
SHIFT = {":": 0x33}  # shift + ;


def check_cert(host):
    ctx = ssl.create_default_context()
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE
    with socket.create_connection((host, 443), timeout=10) as s, ctx.wrap_socket(s) as t:
        fp = hashlib.sha256(t.getpeercert(binary_form=True)).hexdigest()
    if fp != PINNED_SHA256:
        sys.exit(f"certificate mismatch ({fp}), refusing to send the password")
    return ctx


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    host, vm, text = sys.argv[1], sys.argv[2], sys.argv[3]
    if "--enter" in sys.argv[4:]:
        text += "\n"
    events = []
    for ch in text:
        if ch in SHIFT:
            events.append(f"<keyEvents><usbHidCode>{(SHIFT[ch] << 16) | 7}</usbHidCode>"
                          "<modifiers><leftShift>true</leftShift></modifiers></keyEvents>")
        elif HID.get(ch):
            events.append(f"<keyEvents><usbHidCode>{(HID[ch] << 16) | 7}</usbHidCode></keyEvents>")
        else:
            sys.exit(f"unsupported character: {ch!r}")

    ctx = check_cert(host)
    jar = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPSHandler(context=ctx),
                                         urllib.request.HTTPCookieProcessor(jar))

    def soap(body):
        env = ('<?xml version="1.0" encoding="UTF-8"?><soapenv:Envelope '
               'xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/"><soapenv:Body>'
               f'{body}</soapenv:Body></soapenv:Envelope>')
        req = urllib.request.Request(f"https://{host}/sdk", env.encode(),
                                     {"Content-Type": "text/xml", "SOAPAction": "urn:vim25/8.0.0.0"})
        try:
            return opener.open(req, timeout=30).read().decode()
        except urllib.error.HTTPError as e:
            msg = e.read().decode()
            fault = msg.split("<faultstring>")[1].split("</faultstring>")[0] if "<faultstring>" in msg else e
            sys.exit(f"ESXi error: {fault}")

    pw = getpass.getpass(f"root password for {host}: ")
    soap('<Login xmlns="urn:vim25"><_this type="SessionManager">ha-sessionmgr</_this>'
         f'<userName>root</userName><password>{escape(pw)}</password></Login>')
    del pw
    out = soap(f'<PutUsbScanCodes xmlns="urn:vim25"><_this type="VirtualMachine">{escape(vm)}</_this>'
               f'<spec>{"".join(events)}</spec></PutUsbScanCodes>')
    sent = out.split("<returnval>")[1].split("</returnval>")[0] if "<returnval>" in out else "?"
    soap('<Logout xmlns="urn:vim25"><_this type="SessionManager">ha-sessionmgr</_this></Logout>')
    print(f"sent {sent} key events to VM {vm}")


if __name__ == "__main__":
    main()
