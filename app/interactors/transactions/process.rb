module Transactions
  class Process < Transactions::ApplicationOrganizer
    organize Transactions::CalculatePoints, Transactions::Apply
  end
end
