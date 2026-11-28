# frozen_string_literal: true
require 'spec_helper'

describe Slack::Messages::Message do
  it 'does not warn about keys that conflict with methods' do
    expect(Hashie.logger).not_to receive(:warn)
    message = described_class.new('file' => { 'size' => 1 })
    expect(message.file['size']).to eq 1
  end
end
