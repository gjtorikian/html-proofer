# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

describe "Maliciousness" do
  it "does not accept non-string input for single file" do
    expect do
      run_proofer(23, :file)
    end.to(raise_error(ArgumentError))
  end

  it "does not accept non-string input for directory" do
    expect do
      run_proofer(["wow/wow"], :directory)
    end.to(raise_error(ArgumentError))
  end

  it "does not accept string input for directories" do
    expect do
      run_proofer("wow/wow", :directories)
    end.to(raise_error(ArgumentError))
  end

  it "does not accept string input for links" do
    expect do
      run_proofer("woo", :links)
    end.to(raise_error(ArgumentError))
  end

  it "does not read a local file that a remote response names" do
    Dir.mktmpdir do |dir|
      local_file = File.join(dir, "local.html")
      File.write(local_file, '<p id="local">local</p>')
      response_body = File.join(dir, "response_body")
      File.write(response_body, local_file)

      StaticFileServer.serving(response_body, content_type: "text/html") do |server|
        proofer = run_proofer_live(["#{server.origin}/page#local"], :links)

        expect(proofer.failed_checks.count).to(eq(1))
        expect(proofer.failed_checks.first.description).to(include("the hash 'local' does not"))
      end
    end
  end

  it "does not read a device that an internal link names" do
    Dir.mktmpdir do |dir|
      page = File.join(dir, "page.html")
      device = File.join([".."] * (dir.count("/") + 1), File::NULL)
      File.write(page, %(<a href="#{device}#hash">Device</a>))
      allow(File).to(receive(:read).and_call_original)

      proofer = run_proofer_live(page, :file, disable_external: true)

      expect(File).not_to(have_received(:read).with(File::NULL))
      expect(proofer.failed_checks.first.description).to(include("the hash 'hash' does not"))
    end
  end

  describe "with a bad PDF" do
    def check_pdf(content)
      Dir.mktmpdir do |dir|
        pdf = File.join(dir, "bad.pdf")
        File.binwrite(pdf, content)

        StaticFileServer.serving(pdf, content_type: "application/pdf") do |server|
          run_proofer_live(["#{server.origin}/bad.pdf#page=1"], :links)
        end
      end
    end

    def pdf_with_trailer(entries)
      <<~PDF
        %PDF-1.4
        xref
        0 1
        0000000000 65535 f#{" "}
        trailer
        <</Size 1 /Root 1 0 R #{entries}>>
        startxref
        9
        %%EOF
      PDF
    end

    it "continues after an error that is not a PDF::Reader error" do
      content = pdf_with_trailer("/Encrypt 5")
      expect { PDF::Reader.new(StringIO.new(content)) }.to(raise_error(NoMethodError))

      expect(check_pdf(content).failed_checks).to(eq([]))
    end

    it "continues after a stack overflow" do
      content = pdf_with_trailer("/Prev 9")
      expect { PDF::Reader.new(StringIO.new(content)) }.to(raise_error(SystemStackError))

      expect(check_pdf(content).failed_checks).to(eq([]))
    end

    it "stops a parse that does not end" do
      stub_const("HTMLProofer::UrlValidator::PDF_TIMEOUT", 0.2)
      content = <<~PDF
        %PDF-1.5
        4 0 obj
        <</Type/XRef /Size 5 /Index [0 99999999999] /Root 1 0 R /W [0 0 0] /Length 4>>
        stream
        abcd
        endstream
        endobj
        startxref
        9
        %%EOF
      PDF

      proofer = Timeout.timeout(5) { check_pdf(content) }
      expect(proofer.failed_checks).to(eq([]))
    end
  end
end
