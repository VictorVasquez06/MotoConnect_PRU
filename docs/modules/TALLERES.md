# Módulo de Talleres - MotoConnect

## Descripción

El módulo de talleres permite a los usuarios buscar y encontrar talleres mecánicos de motocicletas cercanos, ver información detallada y calificarlos.

## Características

- Listado de talleres mecánicos
- Búsqueda por nombre
- Detalle de taller con información completa
- Ubicación en mapa
- Navegación al taller
- Sistema de calificaciones
- Contacto directo (teléfono, WhatsApp)

## Archivos del Módulo

### Pantallas

| Archivo | Descripción |
|---------|-------------|
| `presentation/views/talleres/talleres_screen.dart` | Listado de talleres |
| `presentation/views/talleres/taller_detail_screen.dart` | Detalle de taller |

### BLoC

| Archivo | Descripción |
|---------|-------------|
| `presentation/blocs/talleres/talleres_bloc.dart` | Lógica de talleres |
| `presentation/blocs/talleres/talleres_event.dart` | Eventos |
| `presentation/blocs/talleres/talleres_state.dart` | Estados |

### Casos de Uso

| Archivo | Descripción |
|---------|-------------|
| `domain/usecases/talleres/get_talleres_usecase.dart` | Obtener talleres |
| `domain/usecases/talleres/get_taller_details_usecase.dart` | Detalle |
| `domain/usecases/talleres/rate_taller_usecase.dart` | Calificar |

### Repositorio y Servicio

| Archivo | Descripción |
|---------|-------------|
| `data/repositories/taller_repository.dart` | Abstracción |
| `data/services/api/taller_api_service.dart` | API |

### Modelos

| Archivo | Descripción |
|---------|-------------|
| `data/models/taller_model.dart` | Modelo de taller |
| `data/models/taller_details_models.dart` | Modelos adicionales |

## Modelo de Datos

### TallerModel

```dart
class TallerModel {
  final String id;
  final String nombre;
  final String? descripcion;
  final String direccion;
  final double ubicacionLat;
  final double ubicacionLng;
  final String? telefono;
  final String? whatsapp;
  final String? email;
  final String? sitioWeb;
  final String? horarioApertura;
  final String? horarioCierre;
  final List<String>? diasServicio;
  final List<String>? servicios;
  final String? imagenUrl;
  final double rating;
  final int totalResenas;
  final bool verificado;
}
```

## Estados del TalleresBloc

```dart
abstract class TalleresState {}

class TalleresInitial extends TalleresState {}

class TalleresLoading extends TalleresState {}

class TalleresLoaded extends TalleresState {
  final List<TallerModel> talleres;
  final LatLng? currentLocation;
}

class TallerDetailLoaded extends TalleresState {
  final TallerModel taller;
  final List<ReviewModel> reviews;
  final double distanceKm;
}

class TalleresError extends TalleresState {
  final String message;
}
```

## Eventos del TalleresBloc

```dart
abstract class TalleresEvent {}

class LoadTalleres extends TalleresEvent {}

class LoadTallerDetail extends TalleresEvent {
  final String tallerId;
}

class SearchTalleres extends TalleresEvent {
  final String query;
}

class LoadTalleresCercanos extends TalleresEvent {
  final double lat;
  final double lng;
  final double radio;  // km
}

class RateTaller extends TalleresEvent {
  final String tallerId;
  final int rating;
  final String? comentario;
}

class RefreshTalleres extends TalleresEvent {}
```

## UI del Módulo

### Card de Taller

```dart
Card(
  child: InkWell(
    onTap: () => _openTallerDetail(taller.id),
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          // Imagen
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: taller.imagenUrl != null
              ? Image.network(
                  taller.imagenUrl!,
                  width: 80,
                  height: 80,
                  fit: BoxFit.cover,
                )
              : Container(
                  width: 80,
                  height: 80,
                  color: Colors.grey.shade300,
                  child: Icon(Icons.build, size: 40),
                ),
          ),

          SizedBox(width: 16),

          // Información
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre y verificado
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        taller.nombre,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (taller.verificado)
                      Icon(Icons.verified, color: Colors.blue, size: 20),
                  ],
                ),

                SizedBox(height: 4),

                // Dirección
                Text(
                  taller.direccion,
                  style: TextStyle(color: Colors.grey.shade600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                SizedBox(height: 8),

                // Rating
                Row(
                  children: [
                    ...List.generate(5, (index) {
                      return Icon(
                        index < taller.rating.round()
                          ? Icons.star
                          : Icons.star_border,
                        color: Colors.amber,
                        size: 16,
                      );
                    }),
                    SizedBox(width: 8),
                    Text(
                      '${taller.rating.toStringAsFixed(1)} (${taller.totalResenas})',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
)
```

### Pantalla de Detalle

```dart
Scaffold(
  body: CustomScrollView(
    slivers: [
      // Header con imagen
      SliverAppBar(
        expandedHeight: 200,
        flexibleSpace: FlexibleSpaceBar(
          background: taller.imagenUrl != null
            ? Image.network(taller.imagenUrl!, fit: BoxFit.cover)
            : Container(
                color: Colors.grey.shade300,
                child: Icon(Icons.build, size: 80),
              ),
        ),
      ),

      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre y badge
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      taller.nombre,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (taller.verificado)
                    Chip(
                      avatar: Icon(Icons.verified, size: 16),
                      label: Text('Verificado'),
                    ),
                ],
              ),
            ),

            // Rating
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  RatingBar(rating: taller.rating),
                  SizedBox(width: 8),
                  Text('${taller.totalResenas} reseñas'),
                ],
              ),
            ),

            Divider(height: 32),

            // Información de contacto
            _buildInfoSection(
              icon: Icons.location_on,
              title: 'Dirección',
              content: taller.direccion,
            ),
            if (taller.telefono != null)
              _buildInfoSection(
                icon: Icons.phone,
                title: 'Teléfono',
                content: taller.telefono!,
                onTap: () => _callPhone(taller.telefono!),
              ),
            if (taller.whatsapp != null)
              _buildInfoSection(
                icon: Icons.chat,
                title: 'WhatsApp',
                content: taller.whatsapp!,
                onTap: () => _openWhatsApp(taller.whatsapp!),
              ),
            if (taller.horarioApertura != null)
              _buildInfoSection(
                icon: Icons.access_time,
                title: 'Horario',
                content: '${taller.horarioApertura} - ${taller.horarioCierre}',
              ),

            Divider(height: 32),

            // Servicios
            if (taller.servicios != null && taller.servicios!.isNotEmpty)
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Servicios', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: taller.servicios!.map((s) => Chip(label: Text(s))).toList(),
                    ),
                  ],
                ),
              ),

            // Mapa
            Container(
              height: 200,
              margin: EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(taller.ubicacionLat, taller.ubicacionLng),
                    zoom: 15,
                  ),
                  markers: {
                    Marker(
                      markerId: MarkerId('taller'),
                      position: LatLng(taller.ubicacionLat, taller.ubicacionLng),
                    ),
                  },
                  zoomControlsEnabled: false,
                  scrollGesturesEnabled: false,
                ),
              ),
            ),

            // Reseñas
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reseñas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 16),
                  ...reviews.map((r) => ReviewCard(review: r)).toList(),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  ),

  // Botones de acción
  bottomNavigationBar: Container(
    padding: EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            icon: Icon(Icons.directions),
            label: Text('Cómo llegar'),
            onPressed: () => _navigateToTaller(),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: OutlinedButton.icon(
            icon: Icon(Icons.star),
            label: Text('Calificar'),
            onPressed: () => _showRatingDialog(),
          ),
        ),
      ],
    ),
  ),
)
```

### Diálogo de Calificación

```dart
showDialog(
  context: context,
  builder: (context) => AlertDialog(
    title: Text('Califica este taller'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Rating selector
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            return IconButton(
              icon: Icon(
                index < _selectedRating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 40,
              ),
              onPressed: () => setState(() => _selectedRating = index + 1),
            );
          }),
        ),

        SizedBox(height: 16),

        // Comentario opcional
        TextField(
          controller: _commentController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: 'Comentario (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text('Cancelar'),
      ),
      ElevatedButton(
        onPressed: () {
          bloc.add(RateTaller(
            tallerId: taller.id,
            rating: _selectedRating,
            comentario: _commentController.text,
          ));
          Navigator.pop(context);
        },
        child: Text('Enviar'),
      ),
    ],
  ),
);
```

## Tabla de Base de Datos

```sql
CREATE TABLE talleres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    nombre TEXT NOT NULL,
    descripcion TEXT,
    direccion TEXT NOT NULL,
    ubicacion_lat DOUBLE PRECISION NOT NULL,
    ubicacion_lng DOUBLE PRECISION NOT NULL,
    telefono TEXT,
    whatsapp TEXT,
    email TEXT,
    sitio_web TEXT,
    horario_apertura TEXT,
    horario_cierre TEXT,
    dias_servicio TEXT[],
    servicios TEXT[],
    imagen_url TEXT,
    rating DOUBLE PRECISION DEFAULT 0,
    total_resenas INTEGER DEFAULT 0,
    verificado BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Tabla de reseñas (opcional)
CREATE TABLE resenas_talleres (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    taller_id UUID NOT NULL REFERENCES talleres(id) ON DELETE CASCADE,
    usuario_id UUID NOT NULL REFERENCES usuarios(id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    comentario TEXT,
    fecha TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(taller_id, usuario_id)
);
```

## Métodos del TallerApiService

| Método | Descripción |
|--------|-------------|
| `getTalleres()` | Todos los talleres |
| `getTallerById(tallerId)` | Taller específico |
| `searchTalleres(query)` | Buscar talleres |
| `getTalleresCercanos(lat, lng, radio)` | Talleres cercanos |
| `rateTaller(tallerId, userId, rating, comentario?)` | Calificar |
| `getTallerReviews(tallerId)` | Reseñas |

## Funciones de Contacto

### Llamar por Teléfono

```dart
Future<void> _callPhone(String phone) async {
  final url = Uri.parse('tel:$phone');
  if (await canLaunchUrl(url)) {
    await launchUrl(url);
  }
}
```

### Abrir WhatsApp

```dart
Future<void> _openWhatsApp(String phone) async {
  final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
  final url = Uri.parse('https://wa.me/$cleanPhone');
  if (await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
```

### Navegar al Taller

```dart
Future<void> _navigateToTaller(TallerModel taller) async {
  Navigator.pushNamed(
    context,
    '/rutas',
    arguments: {
      'destino': LatLng(taller.ubicacionLat, taller.ubicacionLng),
      'destinoNombre': taller.nombre,
    },
  );
}
```

## Rutas de Navegación

| Ruta | Pantalla |
|------|----------|
| `/talleres` | TalleresScreen |

---

*Ver también: [COMMUNITY.md](./COMMUNITY.md) para compartir talleres*
