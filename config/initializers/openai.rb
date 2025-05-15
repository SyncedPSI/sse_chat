OpenAI.configure do |config|
  config.access_token = ENV["OPENAI_ACCESS_TOKEN"]
  config.uri_base = "https://dashscope.aliyuncs.com/compatible-mode/v1" # Optional
end
