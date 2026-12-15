# frozen_string_literal: true

require "spec_helper"

# Ethon writes to `Ethon.logger` through Ruby's Logger interface, so Log has
# to answer the level predicates and accept messages as blocks.
describe "Log" do
  it "answers level predicates from the configured level" do
    log = HTMLProofer::Log.new(:warn)

    expect(log.debug?).to(be(false))
    expect(log.info?).to(be(false))
    expect(log.warn?).to(be(true))
    expect(log.error?).to(be(true))
    expect(log.fatal?).to(be(true))
  end

  it "logs a block's message when the level is enabled" do
    log = HTMLProofer::Log.new(:debug)
    allow(log).to(receive(:log))

    log.debug { "from libcurl" }

    expect(log).to(have_received(:log).with(:debug, "from libcurl"))
  end

  it "does not evaluate the block when the level is disabled" do
    log = HTMLProofer::Log.new(:error)
    allow(log).to(receive(:log))
    evaluated = false

    log.debug { evaluated = true }

    expect(log).not_to(have_received(:log))
    expect(evaluated).to(be(false))
  end
end
