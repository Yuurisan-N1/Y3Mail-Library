require "json"
require "socket"
require_relative "../lib/y3mail"

server = TCPServer.new("127.0.0.1", 0)
port = server.addr[1]
otp_polls = 0
thread = Thread.new do
  loop do
    client = server.accept
    request_line = client.gets
    headers = {}
    while (line = client.gets) && line != "\r\n"
      key, value = line.split(": ", 2)
      headers[key.downcase] = value.strip
    end
    length = (headers["content-length"] || "0").to_i
    raw = length.positive? ? client.read(length) : ""
    method, full_path = request_line.split(" ")[0, 2]
    path = full_path.split("?")[0]
    status = 200
    payload = {}
    if headers["x-api-key"] != "test-key"
      status = 401
      payload = { "error" => "unauthorized", "message" => "bad key" }
    elsif path == "/api/mailboxes" && method == "POST"
      body = JSON.parse(raw.empty? ? "{}" : raw)
      addr = if body["shaker"]
               "#{body['localPart']}+abc123def456@y3yuyuyo.my.id"
             else
               "#{body['localPart'] || 'juniper-fox-r9zxy0'}@y3yuyuyo.my.id"
             end
      status = 201
      payload = { "mailbox" => { "address" => addr } }
    elsif path == "/api/otp"
      otp_polls += 1
      payload = { "otp" => (otp_polls < 2 ? nil : "123456"), "email" => nil }
    elsif path == "/api/inbox" && method == "GET"
      payload = { "count" => 1, "emails" => [{ "id" => "1" }] }
    elsif path == "/api/addresses"
      payload = { "domain" => "y3yuyuyo.my.id", "addresses" => [] }
    elsif path == "/api/latest"
      status = 429
      payload = { "error" => "rate_limited", "message" => "slow down" }
    elsif method == "DELETE"
      payload = { "deleted" => true }
    else
      status = 404
      payload = { "error" => "not_found" }
    end
    body = JSON.generate(payload)
    client.write "HTTP/1.1 #{status} OK\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}"
    client.close
  end
end

def assert(cond, msg)
  raise "assert failed: #{msg}" unless cond
end

c = Y3Mail::Client.new("test-key", base_url: "http://127.0.0.1:#{port}")
assert c.create_random["mailbox"]["address"].end_with?("@y3yuyuyo.my.id"), "random"
assert c.create_custom("halo")["mailbox"]["address"] == "halo@y3yuyuyo.my.id", "custom"
assert c.create_shaker("halo")["mailbox"]["address"].include?("+abc123def456@"), "shaker"
assert c.inbox("a@y3yuyuyo.my.id")["count"] == 1, "inbox"
assert c.wait_for_otp("a@y3yuyuyo.my.id", timeout: 5, interval: 0.01) == "123456", "otp"
assert c.addresses["domain"] == "y3yuyuyo.my.id", "addresses"
assert c.delete_email("a@y3yuyuyo.my.id", "1")["deleted"], "delete email"
assert c.delete_inbox("a@y3yuyuyo.my.id")["deleted"], "delete inbox"
begin
  c.latest("a@y3yuyuyo.my.id")
  raise "expected RateLimitError"
rescue Y3Mail::RateLimitError => e
  assert e.status == 429, "rate limit status"
end
begin
  Y3Mail::Client.new("wrong", base_url: "http://127.0.0.1:#{port}").addresses
  raise "expected UnauthorizedError"
rescue Y3Mail::UnauthorizedError => e
  assert e.status == 401, "unauthorized status"
end
thread.kill
server.close
puts "ruby tests ok"
