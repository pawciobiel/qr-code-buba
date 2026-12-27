/// One public list of dangerous sites. To add a list, add a source to
/// [blocklistSources]: the settings and the check use all of them.
abstract interface class BlocklistSource {
  /// Also the name of the file on the phone. Do not change it.
  String get id;

  /// Shown to the user.
  String get name;

  Uri get url;

  /// How old the file must be before the app asks the server again.
  Duration get refreshAfter;

  /// The same, on a connection where the user can pay for the data.
  Duration get refreshAfterMetered;

  /// The ASCII host names in the downloaded [text], in lower case.
  Iterable<String> parse(String text);
}

/// A plain text list with one host on each line.
class HostListSource implements BlocklistSource {
  const HostListSource({
    required this.id,
    required this.name,
    required this.address,
    this.refreshAfter = const Duration(hours: 12),
    this.refreshAfterMetered = const Duration(hours: 12),
    this.ignored = const {},
  });

  @override
  final String id;
  @override
  final String name;
  final String address;
  @override
  final Duration refreshAfter;
  @override
  final Duration refreshAfterMetered;

  /// Hosts that are on the list by mistake: normal sites, and services where
  /// anybody can make a page. An entry for one page, such as
  /// `bad.telegra.ph`, still counts.
  final Set<String> ignored;

  @override
  Uri get url => Uri.parse(address);

  @override
  Iterable<String> parse(String text) => text
      .split('\n')
      .map((line) => line.trim().toLowerCase())
      .where((host) => _host.hasMatch(host) && !ignored.contains(host));

  static final _host = RegExp(r'^[a-z0-9_-]+(\.[a-z0-9_-]+)+$');
}

const List<BlocklistSource> blocklistSources = [
  HostListSource(
    id: 'cert_pl',
    name: 'CERT Polska',
    address: 'https://hole.cert.pl/domains/v2/domains.txt',
    refreshAfter: Duration(hours: 1),
  ),
  // MIT licence. This is our daily copy, see `.github/workflows/lists.yml`: the
  // authors ask apps not to download from their server.
  HostListSource(
    id: 'phishing_database',
    name: 'Phishing.Database',
    address: 'https://github.com/pawciobiel/qr-code-buba/releases/download/lists/phishing-domains.txt.gz',
    refreshAfter: Duration(hours: 24),
    refreshAfterMetered: Duration(hours: 24),
    // Found with a comparison to the 20 000 most popular sites (Tranco).
    ignored: {
      'amazon.ie', 'angelfire.com', 'ffm.to', 'filesusr.com', //
      'genspark.ai', 'getpocket.com', 'linklist.bio', 'lynk.id',
      'mercadolibre.cl', 'mercadolibre.com.ar', 'mercadolibre.com.uy',
      'name.com', 'nflxvideo.net', 'nxcli.io', 'plesk.page',
      'sites.google.com', 'telegra.ph', 'unstoppabledomains.com',
    },
  ),
];
