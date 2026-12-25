require "json"
require "net/http"
require "uri"

module Y3Mail
  VERSION = "0.1.0"
  DEFAULT_BASE_URL = "https://api.y3yuyuyo.my.id"

  class Error < StandardError
    attr_reader :status, :code

    def initialize(message, status = nil, code = nil)
      super(message)
      @status = status
      @code = code
    end
  end

  class UnauthorizedError < Error; end
  class ForbiddenError < Error; end
  class NotFoundError < Error; end
  class RateLimitError < Error; end

  ERRORS = {
    401 => UnauthorizedError,
    403 => ForbiddenError,
    404 => NotFoundError,
    429 => RateLimitError
  }.freeze

  class Client
    def initialize(api_key, base_url: DEFAULT_BASE_URL, timeout: 30)
      raise ArgumentError, "api_key is required, generate one at https://mail.y3yuyuyo.my.id" if api_key.nil? || api_key.empty?

      @api_key = api_key
      @base_url = base_url.sub(%r{/+\z}, "")
      @timeout = timeout
    end

    def create_random
      request("POST", "/api/mailboxes", body: {})
    end

    def create_custom(name)
      request("POST", "/api/mailboxes", body: { "localPart" => name })
    end

    def create_shaker(name)
      request("POST", "/api/mailboxes", body: { "localPart" => name, "shaker" => true })
    end

    def availability(name)
      request("GET", "/api/mailboxes/availability", params: { "localPart" => name })
    end

    def inbox(address, limit: 20)
      request("GET", "/api/inbox", params: { "address" => address, "limit" => limit })
    end

    def latest(address)
      request("GET", "/api/latest", params: { "address" => address })
    end

    def otp(address)
      request("GET", "/api/otp", params: { "address" => address })
    end

    def email(address, id)
      request("GET", "/api/email", params: { "address" => address, "id" => id })
    end

    def addresses
      request("GET", "/api/addresses")
    end

    def delete_email(address, id)
      request("DELETE", "/api/email", params: { "address" => address, "id" => id })
    end

    def delete_inbox(address)
      request("DELETE", "/api/inbox", params: { "address" => address })
    end

    def wait_for_otp(address, timeout: 120, interval: 5)
      deadline = Time.now + timeout
      loop do
        result = otp(address)
        return result["otp"] if result["otp"]
        raise Error, "timed out waiting for OTP for #{address}" if Time.now >= deadline

        sleep interval
      end
    end

    private

    def request(method, path, params: nil, body: nil)
      uri = URI(@base_url + path)
      uri.query = URI.encode_www_form(params) if params
      klass = { "GET" => Net::HTTP::Get, "POST" => Net::HTTP::Post,
                "DELETE" => Net::HTTP::Delete }.fetch(method)
      req = klass.new(uri)
      req["X-API-Key"] = @api_key
      req["Accept"] = "application/json"
      req["Content-Type"] = "application/json"
      req["User-Agent"] = "y3mail-ruby/#{VERSION}"
      req.body = JSON.generate(body) unless body.nil?
      begin
        resp = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https",
                               read_timeout: @timeout, open_timeout: @timeout) do |http|
          http.request(req)
        end
      rescue StandardError => e
        raise Error, "network error: #{e.message}"
      end
      payload = begin
        JSON.parse(resp.body.to_s)
      rescue JSON::ParserError
        {}
      end
      status = resp.code.to_i
      return payload if status >= 200 && status < 300

      klass_err = ERRORS.fetch(status, Error)
      raise klass_err.new(payload["message"] || payload["error"] || "HTTP #{status}",
                          status, payload["error"])
    end
  end
end
