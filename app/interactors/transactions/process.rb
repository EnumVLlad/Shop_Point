module Transactions
  class Process
    include Interactor::Organizer

    organize Transactions::CalculatePoints, Transactions::Apply
  end
end
