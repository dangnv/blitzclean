import Testing

@testable import BlitzClean

struct PaypalValidationTests {
  @Test(arguments: [
    "https://paypal.me/dmobi",
    "https://www.paypal.me/dmobi/5USD",
    "https://paypal.com/donate/?hosted_button_id=ABC123",
    "https://www.paypal.com/ncp/payment/ABCDEF12345GH",
    "https://www.paypal.com/paypalme/dmobi",
    "https://www.paypal.com/paypalme/dmobi/10.50EUR",
    "https://www.paypal.com/donate?business=ABCD1234&currency_code=USD",
    "https://www.paypal.com/cgi-bin/webscr?cmd=_donations&business=ABCD1234",
    "https://www.paypal.com/donate/?business=donate%40dmobi.tech&currency_code=USD",
    "https://www.paypal.com/cgi-bin/webscr?cmd=_s-xclick&hosted_button_id=ABCD1234",
  ])
  func acceptsServerSupportedDonationLinks(_ url: String) {
    #expect((DonateConfig.Paypal(url: url, label: "", note: "").validatedURL != nil) == true)
  }

  @Test(arguments: [
    "",
    "http://paypal.me/dmobi",
    "https://evil.com/paypal.me/dmobi",
    "https://paypal.me.evil.com/dmobi",
    "https://sub.paypal.com/donate",
    "https://user:pass@paypal.me/dmobi",
    "https://user@paypal.com/donate",
    "https://paypal.me:8443/dmobi",
    "https://paypal.me:443/dmobi",
    "https:////paypal.me/dmobi",
    "https:\\\\paypal.me/dmobi",
    "https://paypal.me\\evil",
    "https://paypal.me/dmobi\nfoo",
    "javascript:alert(1)",
    "https://www.paypal.com/signin?returnUri=https://evil.example",
    "https://www.paypal.com/",
    "https://www.paypal.com/myaccount/transfer",
    "https://paypal.me/dmobi/extra/path",
    "https://paypal.me/dmobi?x=1",
    "https://paypal.me/dmobi#frag",
    "https://www.paypal.com/donate/?hosted_button_id=ABCD1234&return=https://evil.example",
    "https://www.paypal.com/donate/?hosted_button_id=ABCD1234&cancel_return=//evil.example",
    "https://www.paypal.com/donate/?hosted_button_id=ABCD1234&return=javascript:alert(1)",
    "https://www.paypal.com/donate?business=ABCD1234&return=+javascript%3Aalert(1)",
    "https://www.paypal.com/donate?business=ABCD1234&return=%2F%2Fevil.example",
    "https://www.paypal.com/donate?business=ABCD1234&return=%5Cevil.example",
    "https://paypal.me/dmobi#",
    "https://paypal.com/donate?hosted_button_id=ABCD1234%0A",
    "https://paypal.com/donate?business=ABCD1234%0A",
    "https://paypal.com/donate?business=ABCD1234&note=%00",
    "https://paypal.com/donate?business=ABCD1234&note=%0D",

    "https://www.paypal.com/donate",
    "https://www.paypal.com/donate/?item_name=DMOBI",
    "https://www.paypal.com/cgi-bin/webscr",
    "https://www.paypal.com/cgi-bin/webscr?cmd=_donations",
    "https://www.paypal.com/cgi-bin/webscr?cmd=_s-xclick&business=ABCD1234",
  ])
  func rejectsServerRejectedRedirectAndRecipientLinks(_ url: String) {
    #expect((DonateConfig.Paypal(url: url, label: "", note: "").validatedURL != nil) == false)
  }

}
