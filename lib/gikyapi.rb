require "json"
require "net/http"
require "securerandom"
require "uri"

module GikyApi
  VERSION = "1.0.0"
  DEFAULT_BASE_URL = "https://gikyapi.com"
  TERMINAL_STATUSES = %w[succeeded completed failed canceled cancelled].freeze

  class Error < StandardError
    attr_reader :status, :body

    def initialize(message, status: 0, body: nil)
      super(message)
      @status = status
      @body = body
    end
  end

  class Client
    attr_reader :api_key, :base_url

    def initialize(api_key: ENV["GIKY_API_KEY"] || ENV["AI_API_KEY"], base_url: DEFAULT_BASE_URL, timeout: 30)
      @api_key = api_key.to_s
      @base_url = base_url.to_s.sub(%r{/+$}, "")
      @timeout = timeout
    end

    def list_models(kind: nil)
      data = request(:get, "/api/catalog", auth: false)
      models = data.is_a?(Hash) && data["models"].is_a?(Array) ? data["models"] : []
      return models unless kind
      models.select { |m| m["kind"].to_s.downcase == kind.to_s.downcase }
    end

    def get_balance
      request(:get, "/v1/balance")
    end

    def create_task(model:, input: {}, operation: nil, webhook_url: nil, idempotency_key: SecureRandom.uuid)
      body = { model: model, input: input }
      body[:operation] = operation if operation
      body[:webhook_url] = webhook_url if webhook_url
      request(:post, "/v1/tasks", body: body, idempotency_key: idempotency_key)
    end

    def get_task(task_id)
      request(:get, "/v1/tasks/#{URI.encode_www_form_component(task_id.to_s)}")
    end

    def cancel_task(task_id)
      request(:post, "/v1/tasks/#{URI.encode_www_form_component(task_id.to_s)}/cancel")
    end

    def wait_for_task(task_id, poll_interval: 2.0, timeout: 300.0)
      deadline = Time.now + timeout
      loop do
        task = get_task(task_id)
        return task if TERMINAL_STATUSES.include?(task["status"].to_s.downcase)
        raise Error.new("Timed out waiting for task #{task_id}", status: 408, body: task) if Time.now >= deadline
        sleep(poll_interval)
      end
    end

    private

    def request(method, path, body: nil, auth: true, idempotency_key: nil)
      uri = URI.parse("#{@base_url}#{path}")
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.read_timeout = @timeout
      http.open_timeout = @timeout

      req_class = method == :post ? Net::HTTP::Post : Net::HTTP::Get
      req = req_class.new(uri.request_uri)
      req["Accept"] = "application/json"
      req["User-Agent"] = "gikyapi-ruby/#{VERSION}"
      if auth
        raise Error.new("Missing Giky API key", status: 401) if @api_key.empty?
        req["Authorization"] = "Bearer #{@api_key}"
      end
      req["Idempotency-Key"] = idempotency_key if idempotency_key
      if body
        req["Content-Type"] = "application/json"
        req.body = JSON.generate(body)
      end

      res = http.request(req)
      parsed = res.body && !res.body.empty? ? (JSON.parse(res.body) rescue res.body) : {}
      unless res.is_a?(Net::HTTPSuccess)
        msg = parsed.is_a?(Hash) ? (parsed.dig("error", "message") || parsed["message"] || "HTTP #{res.code}") : "HTTP #{res.code}"
        raise Error.new(msg, status: res.code.to_i, body: parsed)
      end
      parsed
    end
  end
end
