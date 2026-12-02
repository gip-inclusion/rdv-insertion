# Temporary fix for https://github.com/teamcapybara/capybara/issues/2865, taken from that issue.
# Chrome >= 158 rejects the "*" origin capybara 3.40.0 passes to Storage.clearDataForOrigin when it resets the
# session between two examples: every js feature spec fails on teardown with "invalid argument: * is not a valid URL".
# To remove once a capybara release ships a fix (upstream PRs #2867 and #2868).
module ClearStorageWithoutWildcardOrigin
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    types = params[:storageTypes].to_s.split(",")
    super("Network.clearBrowserCookies") if types.delete("cookies")

    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin, storageTypes: types.join(","))) if origin && types.any?
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ClearStorageWithoutWildcardOrigin)
