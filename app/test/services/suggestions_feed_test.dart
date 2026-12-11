import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'après la 4e publication, ou après la dernière si le Feed est court',
    () {
      expect(positionSuggestionsDansLeFeed(12), 4);
      expect(positionSuggestionsDansLeFeed(4), 4);
      expect(positionSuggestionsDansLeFeed(2), 2);
    },
  );
}
