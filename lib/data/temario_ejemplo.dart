import '../models/temario.dart';

const temarioEjemplo = Temario(
  'El agua en la comunidad',
  'Ciencia y Tecnología',
  '5.º de primaria',
  [
    Unidad(
      'El ciclo del agua',
      'Indaga mediante métodos científicos para construir sus conocimientos.',
      [
        Semana(
          1,
          'Cambios de estado',
          'Observamos cómo cambia el agua con el calor y registramos lo que ocurre.',
        ),
        Semana(
          2,
          'Evaporación y condensación',
          'Dibujamos el ciclo del agua y relacionamos cada etapa con nuestras observaciones.',
        ),
      ],
    ),
  ],
);
