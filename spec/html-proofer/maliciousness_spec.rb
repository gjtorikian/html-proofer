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

  # The specs simulate the errors, because the PDFs that cause them are
  # different for each version of pdf-reader.
  describe "with a bad PDF" do
    def check_pdf
      pdf = File.join(FIXTURES_DIR, "links", "two_pages.pdf")

      StaticFileServer.serving(pdf, content_type: "application/pdf") do |server|
        run_proofer_live(["#{server.origin}/bad.pdf#page=1"], :links)
      end
    end

    [NoMethodError, SystemStackError].each do |error|
      it "continues after a #{error}" do
        allow(PDF::Reader).to(receive(:new).and_raise(error))

        expect(check_pdf.failed_checks).to(eq([]))
        expect(PDF::Reader).to(have_received(:new))
      end
    end

    it "stops a parse that does not end" do
      stub_const("HTMLProofer::UrlValidator::PDF_TIMEOUT", 0.2)
      allow(PDF::Reader).to(receive(:new) { sleep })

      proofer = Timeout.timeout(5) { check_pdf }
      expect(proofer.failed_checks).to(eq([]))
      expect(PDF::Reader).to(have_received(:new))
    end
  end
end
