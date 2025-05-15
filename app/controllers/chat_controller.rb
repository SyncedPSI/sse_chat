# app/controllers/chat_controller.rb
class ChatController < ApplicationController
  include ActionController::Live

  def index
    @messages = Message.all
  end

  def create
    message = Message.create!(content: params[:content], role: "user")

    # 这里应该替换为真实的AI大模型API调用
    real_ai_response(message.content)

    head :ok
  end

  def stream
    response.headers["Content-Type"] = "text/event-stream"
    response.headers["Cache-Control"] = "no-cache"
    response.headers["Last-Modified"] = Time.now.httpdate

    redis = Redis.new(timeout: 10)
    subscription = nil

    begin
      # 心跳机制保持连接（移除 flush 调用）
      ticker = Thread.new do
        while !response.stream.closed?
          response.stream.write(": heartbeat\n\n")
          sleep 15
        end
      end

      # 订阅消息通道（移除 flush 调用）
      subscription = redis.subscribe("message_channel") do |on|
        on.message do |channel, msg|
          break if response.stream.closed?

          begin
            response.stream.write("data: #{msg}\n\n")
          rescue IOError, Errno::EPIPE => e
            Rails.logger.info "Client disconnected: #{e.class}"
            redis.unsubscribe
            break
          end
        end
      end
    rescue Redis::BaseConnectionError => e
      Rails.logger.error "Redis error: #{e.message}"
    ensure
      ticker&.kill
      subscription&.unsubscribe
      redis&.close
      response.stream.close if response.stream.respond_to?(:closed?) && !response.stream.closed?
    end
  end

  private

  def simulate_ai_response(prompt)
    # 这里模拟AI的流式响应，实际应替换为真实API调用
    Thread.new do
      3.times do |i|
        sleep 0.5
        Message.create!(
          content: "这是AI的响应 #{i+1} (#{prompt[0..10]}...)",
          role: "assistant"
        )
        Redis.new.publish("message_channel", Message.last.to_json)
      end
    end
  end

  def real_ai_response(prompt)
    client = OpenAI::Client.new(access_token: ENV["OPENAI_ACCESS_TOKEN"])
    message = Message.create!(content: "", role: "assistant")

    client.chat(
      parameters: {
        model: "qwen-vl-plus",
        messages: [ { role: "user", content: prompt } ],
        stream: proc do |chunk|
          # 处理流式响应
          content = chunk.dig("choices", 0, "delta", "content")
          next unless content
          message.update(content: message.content.to_s + content)
        end
      }
      )
    Redis.new.publish("message_channel", message.to_json)
  end
end
