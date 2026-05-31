require "rails_helper"

RSpec.describe ApplicationOrganizer do
  it "inherits the application interactor behavior and supports organizer workflows" do
    expect(described_class < ApplicationInteractor).to be(true)
    expect(described_class).to respond_to(:organize)
  end
end
