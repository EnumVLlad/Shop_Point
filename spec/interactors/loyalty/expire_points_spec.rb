require "rails_helper"

RSpec.describe Loyalty::ExpirePoints do
  describe ".call" do
    subject(:result) { described_class.call }

    let(:expiration_transactions) { user.transactions.where(source: "expiration") }

    context "with earned bonuses older than 30 days" do
      let(:user) { create(:user, points_balance: 100, tier_points: 100) }
      let!(:old_earning) { create(:transaction, user:, points: 60, source: "purchase", created_at: 45.days.ago) }
      let(:compensation) { expiration_transactions.last }

      it "expires earned bonuses and creates a compensating transaction" do
        expect(result).to be_success
        expect(result.expired_users).to eq(1)
        expect(user.reload.points_balance).to eq(40)
        expect(user.tier_points).to eq(100)
        expect(old_earning.reload.expired_at).to be_present
        expect(compensation).to have_attributes(points: -60, status: "Expired")
      end
    end

    context "with earnings younger than 30 days" do
      let(:user) { create(:user, points_balance: 50, tier_points: 50) }
      let!(:fresh_earning) { create(:transaction, user:, points: 50, source: "purchase", created_at: 10.days.ago) }

      it "does not touch them" do
        result

        expect(user.reload.points_balance).to eq(50)
        expect(fresh_earning.reload.expired_at).to be_nil
        expect(expiration_transactions).to be_empty
      end
    end

    context "when expirable earnings were already processed" do
      let(:user) { create(:user, points_balance: 100, tier_points: 100) }
      let!(:old_earning) { create(:transaction, user:, points: 60, source: "purchase", created_at: 45.days.ago) }

      before do
        described_class.call
        described_class.call
      end

      it "does not double-expire them on a second run" do
        expect(user.reload.points_balance).to eq(40)
        expect(expiration_transactions.count).to eq(1)
      end
    end

    context "when expirable points exceed the current balance" do
      let(:user) { create(:user, points_balance: 20, tier_points: 100) }
      let!(:old_earning) { create(:transaction, user:, points: 100, source: "purchase", created_at: 45.days.ago) }

      it "clamps points_balance to zero instead of going negative" do
        result

        expect(user.reload.points_balance).to eq(0)
      end
    end

    context "with expiration and redemption transactions" do
      let(:user) { create(:user, points_balance: 100, tier_points: 100) }
      let!(:expiration) { create(:transaction, user:, points: -30, source: "expiration", status: "Expired", created_at: 45.days.ago) }

      it "only expires earning transactions" do
        result

        expect(user.reload.points_balance).to eq(100)
        expect(expiration_transactions.count).to eq(1)
      end
    end

    context "with multiple expirable earnings for one user" do
      let(:user) { create(:user, points_balance: 200, tier_points: 200) }
      let!(:first_old_earning) { create(:transaction, user:, points: 50, source: "purchase", created_at: 40.days.ago, order_number: "OLD-1") }
      let!(:second_old_earning) { create(:transaction, user:, points: 70, source: "purchase", created_at: 60.days.ago, order_number: "OLD-2") }

      it "aggregates them into one compensating transaction" do
        result

        expect(user.reload.points_balance).to eq(80)
        expect(expiration_transactions.count).to eq(1)
        expect(expiration_transactions.sum(:points)).to eq(-120)
      end
    end
  end
end