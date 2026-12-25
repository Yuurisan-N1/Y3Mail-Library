const DEFAULT_BASE_URL = "https://api.y3yuyuyo.my.id";

class Y3MailError extends Error {
  constructor(message, status, code) {
    super(message);
    this.name = this.constructor.name;
    this.status = status;
    this.code = code;
  }
}
class UnauthorizedError extends Y3MailError {}
class ForbiddenError extends Y3MailError {}
class NotFoundError extends Y3MailError {}
class RateLimitError extends Y3MailError {}

const ERRORS = { 401: UnauthorizedError, 403: ForbiddenError,
                 404: NotFoundError, 429: RateLimitError };

class Client {
  constructor(apiKey, options = {}) {
    if (!apiKey) throw new Error("apiKey is required, generate one at https://mail.y3yuyuyo.my.id");
    this.apiKey = apiKey;
    this.baseUrl = (options.baseUrl || DEFAULT_BASE_URL).replace(/\/$/, "");
    this.fetch = options.fetch || globalThis.fetch;
  }

  async request(method, path, params, body) {
    let url = this.baseUrl + path;
    if (params) url += "?" + new URLSearchParams(params).toString();
    let resp;
    try {
      resp = await this.fetch(url, {
        method,
        headers: {
          "X-API-Key": this.apiKey,
          "Accept": "application/json",
          "Content-Type": "application/json",
        },
        body: body === undefined ? undefined : JSON.stringify(body),
      });
    } catch (e) {
      throw new Y3MailError("network error: " + e.message);
    }
    const payload = await resp.json().catch(() => ({}));
    if (!resp.ok) {
      const Cls = ERRORS[resp.status] || Y3MailError;
      throw new Cls(payload.message || payload.error || "HTTP " + resp.status,
                    resp.status, payload.error);
    }
    return payload;
  }

  createRandom() { return this.request("POST", "/api/mailboxes", null, {}); }
  createCustom(name) { return this.request("POST", "/api/mailboxes", null, { localPart: name }); }
  createShaker(name) { return this.request("POST", "/api/mailboxes", null, { localPart: name, shaker: true }); }
  availability(name) { return this.request("GET", "/api/mailboxes/availability", { localPart: name }); }
  inbox(address, limit = 20) { return this.request("GET", "/api/inbox", { address, limit }); }
  latest(address) { return this.request("GET", "/api/latest", { address }); }
  otp(address) { return this.request("GET", "/api/otp", { address }); }
  email(address, id) { return this.request("GET", "/api/email", { address, id }); }
  addresses() { return this.request("GET", "/api/addresses"); }
  deleteEmail(address, id) { return this.request("DELETE", "/api/email", { address, id }); }
  deleteInbox(address) { return this.request("DELETE", "/api/inbox", { address }); }

  async waitForOtp(address, timeoutMs = 120000, intervalMs = 5000) {
    const deadline = Date.now() + timeoutMs;
    for (;;) {
      const result = await this.otp(address);
      if (result.otp) return result.otp;
      if (Date.now() >= deadline) throw new Y3MailError("timed out waiting for OTP for " + address);
      await new Promise((r) => setTimeout(r, intervalMs));
    }
  }
}

module.exports = { Client, Y3MailError, UnauthorizedError, ForbiddenError,
                   NotFoundError, RateLimitError, DEFAULT_BASE_URL };
