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
      # `File.file?` rejects devices and pipes, which can supply data with no end.
      parse_html(File.file?(path) ? File.read(path) : path)
    end

    def parse_html(content)
      Nokogiri::HTML5(content, max_errors: -1)
    end
  end
end
