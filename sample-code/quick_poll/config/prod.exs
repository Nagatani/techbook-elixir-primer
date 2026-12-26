import Config

# Force using SSL in production. This also sets the "strict-security-transport" header,
# known as HSTS. If you have a health check endpoint, you may want to exclude it below.
# Note `:force_ssl` is required to be set at compile-time.
config :quick_poll, QuickPollWeb.Endpoint,
  force_ssl: [
    rewrite_on: [:x_forwarded_proto],
    exclude: [
      # paths: ["/health"],
      hosts: ["localhost", "127.0.0.1"]
    ]
  ]

# Do not print debug messages in production
config :logger, level: :info

# 集める道具が読みやすいように、1件を1行のJSONで出す
config :logger, :default_handler,
  formatter:
    {QuickPoll.JSONFormatter, %{metadata: [:request_id, :poll_id]}}

# Runtime production configuration, including reading
# of environment variables, is done on config/runtime.exs.
