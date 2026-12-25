import json
import time
import urllib.error
import urllib.parse
import urllib.request

__version__ = "0.1.0"
DEFAULT_BASE_URL = "https://api.y3yuyuyo.my.id"


class Y3MailError(Exception):
    def __init__(self, message, status=None, code=None):
        super().__init__(message)
        self.status = status
        self.code = code


class UnauthorizedError(Y3MailError):
    pass


class ForbiddenError(Y3MailError):
    pass


class NotFoundError(Y3MailError):
    pass


class RateLimitError(Y3MailError):
    pass


_ERRORS = {401: UnauthorizedError, 403: ForbiddenError,
           404: NotFoundError, 429: RateLimitError}


class Client:
    def __init__(self, api_key, base_url=DEFAULT_BASE_URL, timeout=30):
        if not api_key:
            raise ValueError("api_key is required, generate one at https://mail.y3yuyuyo.my.id")
        self.api_key = api_key
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout

    def _request(self, method, path, params=None, body=None):
        url = self.base_url + path
        if params:
            url += "?" + urllib.parse.urlencode(params)
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "X-API-Key": self.api_key,
            "Accept": "application/json",
            "Content-Type": "application/json",
            "User-Agent": "y3mail-python/" + __version__,
        })
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as resp:
                return json.loads(resp.read().decode() or "{}")
        except urllib.error.HTTPError as e:
            payload = {}
            try:
                payload = json.loads(e.read().decode() or "{}")
            except Exception:
                pass
            code = payload.get("error")
            message = payload.get("message") or code or ("HTTP %s" % e.code)
            raise _ERRORS.get(e.code, Y3MailError)(message, status=e.code, code=code)
        except urllib.error.URLError as e:
            raise Y3MailError("network error: %s" % e.reason)

    def create_random(self):
        return self._request("POST", "/api/mailboxes", body={})

    def create_custom(self, name):
        return self._request("POST", "/api/mailboxes", body={"localPart": name})

    def create_shaker(self, name):
        return self._request("POST", "/api/mailboxes",
                             body={"localPart": name, "shaker": True})

    def availability(self, name):
        return self._request("GET", "/api/mailboxes/availability",
                             params={"localPart": name})

    def inbox(self, address, limit=20):
        return self._request("GET", "/api/inbox",
                             params={"address": address, "limit": limit})

    def latest(self, address):
        return self._request("GET", "/api/latest", params={"address": address})

    def otp(self, address):
        return self._request("GET", "/api/otp", params={"address": address})

    def email(self, address, email_id):
        return self._request("GET", "/api/email",
                             params={"address": address, "id": email_id})

    def addresses(self):
        return self._request("GET", "/api/addresses")

    def delete_email(self, address, email_id):
        return self._request("DELETE", "/api/email",
                             params={"address": address, "id": email_id})

    def delete_inbox(self, address):
        return self._request("DELETE", "/api/inbox", params={"address": address})

    def wait_for_otp(self, address, timeout=120, interval=5):
        deadline = time.time() + timeout
        while True:
            result = self.otp(address)
            if result.get("otp"):
                return result["otp"]
            if time.time() >= deadline:
                raise Y3MailError("timed out waiting for OTP for " + address)
            time.sleep(interval)
