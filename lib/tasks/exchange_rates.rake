namespace :exchange_rates do
  desc "Download current exchange rates from the central bank"
  task update: :environment do
    result = UpdateExchangeRatesJob.perform_now

    if result&.success?
      result.updated.each { |code, rate| puts "1 EUR = #{rate.to_s('F')} #{code}" }
    else
      puts "Exchange rates were not updated; the previous rates stay in use."
    end
  end
end
