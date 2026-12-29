# frozen_string_literal: true

require "pdf-reader"
require "timeout"

module HTMLProofer
  class UrlValidator
    include HTMLProofer::Utils

    # The maximum time, in seconds, to find the page count of one PDF.
    PDF_TIMEOUT = 10

    def initialize(runner)
      @runner = runner

      @cache = @runner.cache
      @logger = @runner.logger

      @failed_checks = []
    end

    # PDF fragment identifiers (RFC 8118) are `&`-separated `key=value`
    # pairs, such as `page=3&zoom=100`. Returns the raw value of the `page`
    # key, or nil when the fragment doesn't carry one. The other keys
    # (nameddest, zoom, view, search, ...) need a viewer to verify.
    private def pdf_fragment_page(fragment)
      fragment.split("&").each do |pair|
        key, value = pair.split("=", 2)
        return value if key == "page" && !value.nil?
      end

      nil
    end

    # `page` must be a positive integer no greater than the document's page
    # count; the spec allows nothing else.
    private def pdf_page_exists?(page, page_count)
      return false unless /\A\d+\z/.match?(page)

      page.to_i.between?(1, page_count)
    end

    # Pages in a PDF, read from a path or an IO. Returns nil when the
    # document can't be read as a PDF: the link check can still say the file
    # exists, but nothing about what's in it.
    #
    # A remote server can control the document. A bad document can cause errors
    # that are not PDF::Reader errors, a stack overflow, or a loop with no end.
    # One bad document must not stop the run.
    private def pdf_page_count(source)
      Timeout.timeout(PDF_TIMEOUT) { PDF::Reader.new(source).page_count }
    rescue StandardError, SystemStackError => e
      @logger.log(:debug, "Could not read PDF to verify its hash: #{e.message}")
      nil
    end
  end
end
