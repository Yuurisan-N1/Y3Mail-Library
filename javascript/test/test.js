const http = require("http");
const assert = require("assert");
const { Client, UnauthorizedError, RateLimitError } = require("../index.js");

let otpPolls = 0;
const server = http.createServer((req, res) => {
  let raw = "";
  req.on("data", (c) => (raw += c));
  req.on("end", () => {
    const send = (status, payload) => {
      res.writeHead(status, { "Content-Type": "application/json" });
      res.end(JSON.stringify(payload));
    };
    if (req.headers["x-api-key"] !== "test-key")
      return send(401, { error: "unauthorized", message: "bad key" });
    const path = req.url.split("?")[0];
    if (path === "/api/mailboxes" && req.method === "POST") {
      const body = JSON.parse(raw || "{}");
      const addr = body.shaker
        ? body.localPart + "+abc123def456@y3yuyuyo.my.id"
        : (body.localPart || "juniper-fox-r9zxy0") + "@y3yuyuyo.my.id";
      return send(201, { mailbox: { address: addr } });
    }
    if (path === "/api/otp") {
      otpPolls += 1;
      return send(200, { otp: otpPolls < 2 ? null : "123456", email: null });
    }
    if (path === "/api/inbox" && req.method === "GET")
      return send(200, { count: 1, emails: [{ id: "1" }] });
    if (path === "/api/addresses") return send(200, { domain: "y3yuyuyo.my.id", addresses: [] });
    if (path === "/api/latest") return send(429, { error: "rate_limited", message: "slow down" });
    if (req.method === "DELETE") return send(200, { deleted: true });
    return send(404, { error: "not_found" });
  });
});

server.listen(0, "127.0.0.1", async () => {
  const base = "http://127.0.0.1:" + server.address().port;
  const c = new Client("test-key", { baseUrl: base });
  assert.ok((await c.createRandom()).mailbox.address.endsWith("@y3yuyuyo.my.id"));
  assert.strictEqual((await c.createCustom("halo")).mailbox.address, "halo@y3yuyuyo.my.id");
  assert.ok((await c.createShaker("halo")).mailbox.address.includes("+abc123def456@"));
  assert.strictEqual((await c.inbox("a@y3yuyuyo.my.id")).count, 1);
  assert.strictEqual(await c.waitForOtp("a@y3yuyuyo.my.id", 5000, 10), "123456");
  assert.strictEqual((await c.addresses()).domain, "y3yuyuyo.my.id");
  assert.ok((await c.deleteEmail("a@y3yuyuyo.my.id", "1")).deleted);
  assert.ok((await c.deleteInbox("a@y3yuyuyo.my.id")).deleted);
  await assert.rejects(() => c.latest("a@y3yuyuyo.my.id"), RateLimitError);
  await assert.rejects(() => new Client("wrong", { baseUrl: base }).addresses(), UnauthorizedError);
  server.close();
  console.log("javascript tests ok");
});
