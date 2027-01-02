# frozen_string_literal: true

module HTMLProofer
  class Check
    class Images < HTMLProofer::Check
      SCREEN_SHOT_REGEX = /Screen(?: |%20)Shot(?: |%20)\d+-\d+-\d+(?: |%20)at(?: |%20)\d+.\d+.\d+/

      def run
        @html.css("img, source").each do |node|
          @img = create_element(node)

          next if @img.ignore?

          # screenshot filenames should return because of terrible names
          add_failure(
            "image has a terrible filename (#{@img.url.raw_attribute})",
            element: @img,
          ) if terrible_filename?

          # does the image exist?
          if missing_src?
            add_failure("image has no src or srcset attribute", element: @img)
          else
            image_urls.each { |image_url| check_image_url(image_url) }
          end

          # if this is an img element, check that the alt attribute is present
          if @img.img_tag? && !ignore_element?
            if missing_alt_tag? && !ignore_missing_alt?
              add_failure(
                "image #{@img.url.raw_attribute} does not have an alt attribute",
                element: @img,
              )
            elsif (empty_alt_tag? || alt_all_spaces?) && !ignore_empty_alt?
              add_failure(
                "image #{@img.url.raw_attribute} has an alt attribute, but no content",
                element: @img,
              )
            end
          end

          add_failure(
            "image #{@img.url.raw_attribute} uses the http scheme",
            element: @img,
          ) if @runner.enforce_https? && @img.url.http?
        end

        external_urls
      end

      def ignore_missing_alt?
        @runner.options[:ignore_missing_alt]
      end

      def ignore_empty_alt?
        @runner.options[:ignore_empty_alt]
      end

      def ignore_element?
        @img.url.ignore? || @img.aria_hidden?
      end

      def missing_alt_tag?
        @img.node["alt"].nil?
      end

      def empty_alt_tag?
        !missing_alt_tag? && @img.node["alt"].empty?
      end

      def empty_whitespace_alt_tag?
        !missing_alt_tag? && @img.node["alt"].strip.empty?
      end

      def alt_all_spaces?
        !missing_alt_tag? && @img.node["alt"].split.all?(" ")
      end

      def terrible_filename?
        @img.url.to_s =~ SCREEN_SHOT_REGEX
      end

      def missing_src?
        blank?(@img.url.to_s)
      end

      # `src` is still used as a fallback next to several candidates or a
      # descriptor, so it's checked in addition to them
      private def image_urls
        return [@img.url] unless @img.multiple_srcsets? || @img.multiple_sizes?

        srcsets = Array(@img.srcsets_wo_sizes).compact
        urls = srcsets.map do |srcset|
          HTMLProofer::Attribute::Url.new(@runner, srcset, base_url: @img.base_url, source: @img.url.source, filename: @img.url.filename, extract_size: true)
        end

        # don't report the same image twice if `src` is also listed in `srcset`
        return urls if @img.src.nil? || srcsets.include?(@img.src.strip)
        # placeholders, such as `data:,`
        return urls if @img.url.non_http_remote?

        urls << @img.url
      end

      private def check_image_url(image_url)
        return if image_url.ignore?

        if image_url.protocol_relative?
          add_failure(
            "image link #{image_url} is a protocol-relative URL, use explicit https:// instead",
            element: @img,
          )
        elsif image_url.remote?
          add_to_external_urls(image_url, @img)
        elsif !image_url.exists?
          add_failure("internal image #{image_url.raw_attribute} does not exist", element: @img)
        end
      end
    end
  end
end
