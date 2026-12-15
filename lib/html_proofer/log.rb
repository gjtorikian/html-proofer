# frozen_string_literal: true

require "yell"
require "rainbow"

module HTMLProofer
  class Log
    include Yell::Loggable

    STDOUT_LEVELS = [:debug, :info, :warn].freeze
    STDERR_LEVELS = [:error, :fatal].freeze

    def initialize(log_level)
      @logger = Yell.new(
        format: false,
        name: "HTMLProofer",
        level: "gte.#{log_level}",
      ) do |l|
        l.adapter(:stdout, level: "lte.warn")
        l.adapter(:stderr, level: "gte.error")
      end
    end

    def log(level, message)
      log_with_color(level, message)
    end

    def log_with_color(level, message)
      @logger.send(level, colorize(level, message))
    end

    def colorize(level, message)
      color = case level
      when :debug
        :cyan
      when :info
        :blue
      when :warn
        :yellow
      when :error, :fatal
        :red
      end

      if STDOUT_LEVELS.include?(level) ||
          STDERR_LEVELS.include?(level)
        Rainbow(message).send(color)
      else
        message
      end
    end

    # Ethon writes through `Ethon.logger` using Ruby's Logger interface: level
    # predicates, and messages passed either directly or as a block. Ethon 0.19
    # started asking `debug?` before every libcurl verbose line, so a missing
    # method here crashed any run with `typhoeus: { verbose: true }`.
    [:debug, :info, :warn, :error, :fatal].each do |level|
      define_method(:"#{level}?") { @logger.public_send(:"#{level}?") }

      define_method(level) do |message = nil, &block|
        return unless public_send(:"#{level}?")

        message = block.call if message.nil? && block
        log(level, message) unless message.nil?
      end
    end
  end
end
