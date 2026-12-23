import 'dart:convert';
import 'dart:typed_data';

/// Couverture PNG fictive incluse dans le test, lisible sur l'emulateur sans
/// dependance au systeme de fichiers du poste ni au catalogue.
final Uint8List androidTestCover = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAACgAAAA8CAIAAACb22+3AAABXklEQVR42mPkdXVmQAJcyvIMdAFM'
  'DAMERi0etXjU4qFvMQuF+h8EM6KJKKz9T0OLMe3DlMLvAibq2kq8MiYa2UpQMRPtbMWvhYmmtuLR'
  'yERrW3FpHy25yAjnf0a1ZBhCqY8hthJp99CPY2SPkuppavpYsv4rPSzG9OLTzR1UthiznsHlOTwB'
  'jmYImT4myXNUC2qId6V9K6R9K+CCcDaRqYxYi5ED6unmDmQrke2GiGNGBGZkMZLUaXsQzIhpKKY7'
  'nm7uYDrXjL8xxEhqb/HnpW9EBtLzRm48DSDS2lzE2woJcHY9LiokLpJsHeCyGo9bmQbEu/SonXC5'
  'mIkO3sWqnYn+gUzXhgCm65no5l00owZl04fqsYts4ODzMY0SM9xYJnraimz4YApqmnoXbsWg8TEd'
  'vEtsC4TylizWluHI65ijtzKZv4oOcx8T27w9tp7Y7q9VYPNoHA+fMZAhaTEAYKqSVdexOiAAAAAA'
  'SUVORK5CYII=',
);
