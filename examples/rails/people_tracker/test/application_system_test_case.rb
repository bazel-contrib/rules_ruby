require "test_helper"

# Capybara 3.40.0 ends every Chrome session reset with
# Storage.clearDataForOrigin(origin: "*"), which Chrome 158+ rejects with
# "invalid argument: * is not a valid URL". When Chrome rejects it, clear all
# cookies instead. Unlike "*", this does not clear local storage, which this
# app does not use. Remove once a Capybara release includes
# https://github.com/teamcapybara/capybara/pull/2868.
module ChromeResetStorageFallback
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetStorageFallback)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]
end
