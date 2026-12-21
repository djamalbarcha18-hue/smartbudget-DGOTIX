/// Links a report prints but never calls.
///
/// Kept out of the data layer on purpose: the web page's security policy
/// (test/web_csp_test.dart) must allow every address the data layer
/// fetches, and this one is only printed as a QR code for a reader to scan.
library;

/// Where the code closing a report leads. The source tag lets the site
/// count visits that came from a printed or shared report.
// In the Google Play build, the download page: no prices there.
const String kReportQrLink = bool.fromEnvironment('STORE_BUILD')
    ? 'https://dgotix.com/get/?utm_source=report'
    : 'https://dgotix.com/?utm_source=report';
