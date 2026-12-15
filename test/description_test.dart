import 'package:flutter_test/flutter_test.dart';

import 'package:romanillos/location/location_widget.dart';

void main() {
  test('line breaks become <br>, HTML stays as it is', () {
    expect(descriptionToHtml(r'- ¿Qué?\n- Esto'), '- ¿Qué?<br>- Esto');
    expect(descriptionToHtml('uno\ndos'), 'uno<br>dos');
    expect(descriptionToHtml('<p>Hola</p>'), '<p>Hola</p>');
  });
}
