<div align="center">

<img width="100%" alt="header" src="https://capsule-render.vercel.app/api?type=waving&height=210&text=Y3Mail%20Library&fontAlign=50&fontAlignY=36&fontSize=56&desc=Official%20Client%20Libraries%20for%20the%20Y3Mail%20Temp%20Mail%20API&descAlign=50&descAlignY=58"/>

<p>
  <img alt="python" src="https://img.shields.io/badge/Python-3.8%2B-3776AB?logo=python&logoColor=white"/>
  <img alt="javascript" src="https://img.shields.io/badge/Node.js-18%2B-339933?logo=nodedotjs&logoColor=white"/>
  <img alt="ruby" src="https://img.shields.io/badge/Ruby-2.7%2B-CC342D?logo=ruby&logoColor=white"/>
  <img alt="license" src="https://img.shields.io/badge/License-MIT-111111"/>
  <img alt="author" src="https://img.shields.io/badge/by-Yuurisandesu-111111"/>
</p>

<p>
  <b>Y3Mail Library</b> is the official client library for the Y3Mail temp mail API, available for Python, JavaScript, and Ruby.<br/>
  Each client creates disposable mailboxes, reads and searches an inbox, fetches a single email, extracts an OTP code, and can block until an OTP actually arrives, all with the same method names across every language.<br/>
  Built and distributed by <b>Yuurisandesu</b>.
</p>

</div>

---

## Table of Contents

- [Getting an API Key](#getting-an-api-key)
- [Python](#python)
- [JavaScript](#javascript)
- [Ruby](#ruby)
- [API Reference](#api-reference)
- [Errors](#errors)
- [Running the Tests](#running-the-tests)
- [File Structure](#file-structure)
- [Disclaimer](#disclaimer)

---

## Getting an API Key

Every request needs an API key. Generate one at https://mail.y3yuyuyo.my.id and keep it out of source control. All three examples below read it from the `Y3MAIL_API_KEY` environment variable.

```bash
export Y3MAIL_API_KEY=your-key-here
```

---

## Python

**Install:**

```bash
pip install ./python
```

**Usage:**

```python
import os
from y3mail import Client

client = Client(os.environ["Y3MAIL_API_KEY"])
box = client.create_shaker("halo")
address = box["mailbox"]["address"]
print("address:", address)
print("waiting for OTP, send mail to that address")
print("otp:", client.wait_for_otp(address, timeout=120, interval=5))
```

Full package details are in [python/README.md](python/README.md).

---

## JavaScript

**Install:**

```bash
npm install ./javascript
```

Node.js 18 or later is required for the built in `fetch`.

**Usage:**

```javascript
const { Client } = require("y3mail");

(async () => {
  const client = new Client(process.env.Y3MAIL_API_KEY);
  const box = await client.createShaker("halo");
  const address = box.mailbox.address;
  console.log("address:", address);
  console.log("waiting for OTP, send mail to that address");
  console.log("otp:", await client.waitForOtp(address, 120000, 5000));
})();
```

Full package details are in [javascript/README.md](javascript/README.md).

---

## Ruby

**Install:**

```bash
gem build ruby/y3mail.gemspec
gem install ./y3mail-0.1.0.gem
```

**Usage:**

```ruby
require "y3mail"

client = Y3Mail::Client.new(ENV.fetch("Y3MAIL_API_KEY"))
box = client.create_shaker("halo")
address = box["mailbox"]["address"]
puts "address: #{address}"
puts "waiting for OTP, send mail to that address"
puts "otp: #{client.wait_for_otp(address, timeout: 120, interval: 5)}"
```

Full package details are in [ruby/README.md](ruby/README.md).

---

## API Reference

Every method below exists in all three languages. Method names follow each language's own convention: `create_shaker` in Python and Ruby, `createShaker` in JavaScript.

| Method | Description |
|---|---|
| `create_random()` | Creates a new mailbox with a randomly generated address |
| `create_custom(name)` | Creates a mailbox with the given local part |
| `create_shaker(name)` | Creates a mailbox with the given local part plus a random suffix, for a name that is likely already taken |
| `availability(name)` | Checks whether a local part is still free before creating it |
| `inbox(address, limit)` | Lists messages in a mailbox, newest first, up to `limit` entries (default 20) |
| `latest(address)` | Returns the single most recent message in a mailbox |
| `otp(address)` | Reads the most recent message and extracts an OTP code from it, if one is present |
| `email(address, id)` | Fetches one full message by its id |
| `addresses()` | Lists every mailbox created with this API key |
| `delete_email(address, id)` | Deletes a single message from a mailbox |
| `delete_inbox(address)` | Deletes an entire mailbox and all of its messages |
| `wait_for_otp(address, timeout, interval)` | Polls `otp()` on the given interval until a code arrives or the timeout is reached, then raises an error |

All requests go to `https://api.y3yuyuyo.my.id` by default. A custom base URL can be passed when constructing the client if a self hosted instance is used instead.

---

## Errors

A failed request raises a typed error carrying the HTTP status and the server's own error code, so a caller can catch a specific failure without matching on strings.

| HTTP Status | Error Type |
|---|---|
| 401 | `UnauthorizedError` |
| 403 | `ForbiddenError` |
| 404 | `NotFoundError` |
| 429 | `RateLimitError` |
| Any other failure | Base error type, including network errors and timeouts |

**Python:**

```python
from y3mail import RateLimitError

try:
    client.inbox(address)
except RateLimitError as e:
    print("rate limited, status:", e.status)
```

**JavaScript:**

```javascript
const { RateLimitError } = require("y3mail");

try {
  await client.inbox(address);
} catch (e) {
  if (e instanceof RateLimitError) console.log("rate limited, status:", e.status);
}
```

**Ruby:**

```ruby
begin
  client.inbox(address)
rescue Y3Mail::RateLimitError => e
  puts "rate limited, status: #{e.status}"
end
```

---

## Running the Tests

**Python:**

```bash
cd python
python -m pytest tests/
```

**JavaScript:**

```bash
cd javascript
npm test
```

**Ruby:**

```bash
cd ruby
ruby test/test_client.rb
```

---

## File Structure

```text
Y3Mail-Library/
├── examples/
│   ├── example.js                       # JavaScript usage example: create a mailbox and wait for an OTP
│   ├── example.py                       # Python usage example: create a mailbox and wait for an OTP
│   └── example.rb                       # Ruby usage example: create a mailbox and wait for an OTP
├── javascript/
│   ├── test/
│   │   └── test.js                      # JavaScript client test suite
│   ├── index.js                         # JavaScript client implementation
│   ├── package.json                     # Node.js package manifest
│   └── README.md                        # JavaScript package documentation
├── python/
│   ├── tests/
│   │   └── test_client.py               # Python client test suite
│   ├── y3mail/
│   │   └── __init__.py                  # Python client implementation
│   ├── pyproject.toml                   # Python package manifest
│   └── README.md                        # Python package documentation
├── ruby/
│   ├── lib/
│   │   └── y3mail.rb                    # Ruby client implementation
│   ├── test/
│   │   └── test_client.rb               # Ruby client test suite
│   ├── README.md                        # Ruby package documentation
│   └── y3mail.gemspec                   # Ruby gem manifest
├── .gitignore
├── LICENSE                               # MIT License
└── README.md                             # This file
```

---

## Disclaimer

This library is built for educational and technical exploration purposes. Use it wisely and at your own responsibility.