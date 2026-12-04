require 'rails_helper'

# Test suite for the Todo model
RSpec.describe Ticket, type: :model do
  # Association tests
  it { is_expected.to belong_to(:group) }
  it { is_expected.to belong_to(:status) }
  it { is_expected.to belong_to(:priority) }
  it { is_expected.to belong_to(:time_type) }
  # Validation tests
  # ensure columns title and created_by are present before saving
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:details) }
  it { is_expected.to validate_presence_of(:created_by) }
end
