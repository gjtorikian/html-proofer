# frozen_string_literal: true

require "nokogiri"

module HTMLProofer
  module Utils
    def pluralize(count, single, plural)
      "#{count} #{count == 1 ? single : plural}"
    end

    def blank?(obj)
      obj.nil? || obj.empty?
    end

    # Accepts a path or a string of HTML. Do not pass remote content to this
    # method: a string that names a local file causes a read of that file.
    # Use `parse_html` for remote content.
    def create_nokogiri(path)
      content = if File.exist?(path) && !File.directory?(path)
        File.read(path)
      else
        path
      end

      parse_html(content)
    end

    def parse_html(content)
      Nokogiri::HTML5(content, max_errors: -1)
    end
  end
end
