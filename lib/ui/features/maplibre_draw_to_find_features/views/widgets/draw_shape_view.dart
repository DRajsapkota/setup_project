import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_project_starter_template/utils/debouncer.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';

/// Enum representing the available drawing modes.
enum DrawingShape {
  /// Drawing mode for a circle.
  circle,

  /// Drawing mode for a rectangle.
  rectangle,

  /// Drawing mode for a triangle.
  triangle,

  /// Drawing mode for custom freehand shape.
  custom,

  /// None
  none,
}

/// Base sealed class representing the result of a drawing operation.
///
/// This class holds common properties such as the bounding rectangle and center point.
/// It is extended by [CircleShape] and [RectangleShape] to provide specific shape details.
sealed class DrawnShape {
  /// The rectangular bounds that enclose the drawn shape.
  final Rect bounds;

  /// The center point of the drawn shape.
  final Offset center;

  bool contains(Offset point);

  /// Creates a [DrawnShape] with the given [bounds] and [center].
  const DrawnShape({
    required this.bounds,
    required this.center,
  });
}

/// Represents the result of a circle drawing operation.
///
/// Contains additional information such as the [radius] of the circle.
final class CircleShape extends DrawnShape {
  /// The radius of the drawn circle.
  final double radius;

  /// Checks if the given [point] is within the circle.
  @override
  bool contains(Offset point) {
    final dx = point.dx - center.dx;
    final dy = point.dy - center.dy;
    final distanceSquared = dx * dx + dy * dy;
    return distanceSquared <= radius * radius;
  }

  /// Creates a [CircleShape] with the specified [radius], [center], and [bounds].
  const CircleShape({
    required this.radius,
    required super.center,
    required super.bounds,
  });
}

/// Represents the result of a rectangle drawing operation.
///
/// Inherits [bounds] and [center] from [DrawnShape].
final class RectangleShape extends DrawnShape {
  /// Checks if the given [point] is within the rectangle's bounds.
  @override
  bool contains(Offset point) => true;

  /// Creates a [RectangleShape] with the given [bounds] and [center].
  const RectangleShape({
    required super.bounds,
    required super.center,
  });
}

/// Represents the result of a triangle drawing operation.
///
/// Contains the three vertices of the triangle.
final class TriangleShape extends DrawnShape {
  /// The three vertices of the triangle.
  final List<Offset> vertices;

  /// Checks if the given [point] is within the triangle.
  @override
  bool contains(Offset point) {
    if (vertices.length != 3) return false;

    final path = Path();
    path.moveTo(vertices[0].dx, vertices[0].dy);
    path.lineTo(vertices[1].dx, vertices[1].dy);
    path.lineTo(vertices[2].dx, vertices[2].dy);
    path.close();

    return path.contains(point);
  }

  /// Creates a [TriangleShape] with the specified [vertices], [center], and [bounds].
  const TriangleShape({
    required this.vertices,
    required super.center,
    required super.bounds,
  });
}

/// Represents the result of a custom freehand drawing operation.
///
/// Contains the path points that make up the custom shape.
final class CustomShape extends DrawnShape {
  /// The list of points that make up the custom drawn path.
  final List<Offset> vertices;

  /// Checks if the given [point] is within the custom shape bounds.
  @override
  bool contains(Offset point) {
    if (vertices.length < 2) return false;

    final path = Path();
    path.moveTo(vertices[0].dx, vertices[0].dy);
    for (int i = 1; i < vertices.length; i++) {
      path.lineTo(vertices[i].dx, vertices[i].dy);
    }
    path.close();

    return path.contains(point);
  }

  /// Creates a [CustomShape] with the specified [pathPoints], [center], and [bounds].
  const CustomShape({
    required this.vertices,
    required super.center,
    required super.bounds,
  });
}

/// A widget that allows users to draw shapes (circle or rectangle or triangle or any custom)
/// to identify features.
///
/// This widget supports drawing either a circle or a rectangle based on the selected
/// [mode], and notifies when the drawing is complete via [onDrawingComplete].
class DrawShapeView extends StatefulWidget {
  /// Creates a [DrawShapeView] widget.
  ///
  /// The [initialMode] defines whether the drawing starts in circle or rectangle mode.
  /// The [drawingColor] is used to render the shape on the canvas.
  /// The [strokeWidth] sets the thickness of the shape's stroke.
  const DrawShapeView({
    super.key,

    /// Callback triggered when the user completes a drawing.
    ///
    /// The callback provides a [DrawnShape], which can be either
    /// a [CircleShape] or [RectangleShape] depending on the shape drawn.
    this.onDrawingComplete,

    /// Callback triggered when the user start drawing.
    ///
    /// The callback provides a [DrawnShape], which can be either
    /// a [CircleShape] or [RectangleShape] depending on the shape drawing.
    this.onDrawing,

    /// The shape drawing mode. Defaults to [DrawingShape.circle].
    this.mode = DrawingShape.circle,

    /// The color used for drawing shapes. Defaults to [Colors.blue].
    this.drawingColor = Colors.blue,

    /// The stroke width of the shape outline. Defaults to `2.0`.
    this.strokeWidth = 2.0,

    /// Minimum distance between points for custom drawing. Defaults to `5.0`.
    /// Lower values create smoother curves but more points.
    this.drawingTolerance = 5.0,
  });

  /// Callback when the drawing is completed.
  final Function(DrawnShape)? onDrawingComplete;

  /// Callback when the drawing is in progress.
  final Function(DrawnShape)? onDrawing;

  /// The mode to begin drawing in — either circle or rectangle.
  final DrawingShape mode;

  /// The color used for drawing the shape.
  final Color drawingColor;

  /// The width of the shape stroke.
  final double strokeWidth;

  /// Minimum distance between points for custom drawing.
  final double drawingTolerance;

  @override
  State<DrawShapeView> createState() => _DrawShapeViewState();
}

/// State class for [DrawShapeView] that handles drawing gestures and shape generation.
class _DrawShapeViewState extends State<DrawShapeView> {
  /// The currently selected drawing mode (circle or rectangle).
  DrawingShape _currentMode = DrawingShape.circle;

  /// The starting point of the user's drag gesture.
  Offset? _startPoint;

  /// The current point of the user's drag gesture as it updates.
  Offset? _currentPoint;

  /// Whether the user is currently drawing.
  bool _isDrawing = false;

  /// The result of the most recent drawing action, if any.
  DrawnShape? _lastResult;

  /// List of points for custom drawing mode only.
  List<Offset> _vertices = [];

  /// Debouncer for handling drawing callback.
  ///
  final _debouncer = Debouncer();

  @override
  void initState() {
    super.initState();

    // Set the initial drawing mode after the widget is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Set the initial drawing mode after the widget is built.
      _currentMode = widget.mode;
      _clearDrawing();
    });
  }

  @override
  void didUpdateWidget(covariant DrawShapeView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.mode != widget.mode) {
      // Set the initial drawing mode after the widget is built.
      _currentMode = widget.mode;
      _clearDrawing();
    }
  }

  /// Handles the start of a pan (drag) gesture.
  ///
  /// Initializes the starting and current point for drawing.
  void _onPanStart(DragStartDetails details) {
    setState(() {
      _startPoint = details.localPosition;
      _currentPoint = details.localPosition;
      _isDrawing = true;

      // Initialize custom drawing
      if (_currentMode == DrawingShape.custom) {
        _vertices = [details.localPosition];
      }
    });
  }

  /// Updates the current point as the user drags.
  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _currentPoint = details.localPosition;

      // Handle custom drawing path updates
      if (_currentMode == DrawingShape.custom) {
        final lastPoint = _vertices.isNotEmpty ? _vertices.last : null;

        // Only add point if it's far enough from the last point (smoothing)
        if (lastPoint == null ||
            (details.localPosition - lastPoint).distance >=
                widget.drawingTolerance) {
          _vertices.add(details.localPosition);
        }
      }
    });

    // Trigger onDrawing callback after 75 milliseconds.
    _triggerOnDrawingCallback(75);
  }

  /// Finalizes the drawing gesture and computes the resulting shape.
  ///
  /// If a valid shape was drawn, it calls [onDrawingComplete] with the result.
  void _onPanEnd(DragEndDetails details) {
    if (_startPoint != null && _currentPoint != null) {
      final result = _createDrawingResult();
      setState(() {
        _isDrawing = false;
        _lastResult = result;
      });

      if (widget.onDrawingComplete != null && result != null) {
        widget.onDrawingComplete!(result);
      }
    }
  }

  /// Method to handle triggering onDrawing callback
  ///
  /// onDrawing callback is triggered after given milliseconds
  /// default value is 100
  void _triggerOnDrawingCallback([int duration = 100]) {
    _debouncer.debounce(
      Duration(milliseconds: duration),
      () {
        // If onDrawing callback is not null, call it with the result
        if (widget.onDrawing != null) {
          if (_startPoint != null && _currentPoint != null) {
            final result = _createDrawingResult();

            if (result != null) {
              widget.onDrawing?.call(result);
            }
          }
        }
      },
    );
  }

  /// Creates a [DrawnShape] based on the current gesture and drawing mode.
  ///
  /// Returns a [CircleShape] or [RectangleShape] depending on [_currentMode].
  DrawnShape? _createDrawingResult() {
    if (_startPoint == null || _currentPoint == null) return null;

    // Handle result for rectangle drawing
    if (_currentMode == DrawingShape.rectangle) {
      final bounds = Rect.fromPoints(_startPoint!, _currentPoint!);
      final center = bounds.center;

      return RectangleShape(
        bounds: bounds,
        center: center,
      );
    }

    // Handle result for circle drawing
    if (_currentMode == DrawingShape.circle) {
      final dx = _currentPoint!.dx - _startPoint!.dx;
      final dy = _currentPoint!.dy - _startPoint!.dy;

      final radius = sqrt((dx * dx + dy * dy)) / 2;
      final center = Offset(
        (_startPoint!.dx + _currentPoint!.dx) / 2,
        (_startPoint!.dy + _currentPoint!.dy) / 2,
      );
      final bounds = Rect.fromCircle(center: center, radius: radius);

      return CircleShape(
        radius: radius,
        center: center,
        bounds: bounds,
      );
    }

    // Handle result for triangle drawing
    if (_currentMode == DrawingShape.triangle) {
      // Create an equilateral triangle inscribed in the bounding rectangle
      final bounds = Rect.fromPoints(_startPoint!, _currentPoint!);
      final center = bounds.center;

      // Calculate triangle vertices for an isosceles triangle
      // Top vertex at the top center of the bounds
      final topVertex = Offset(center.dx, bounds.top);

      // Bottom left vertex
      final bottomLeftVertex = Offset(bounds.left, bounds.bottom);

      // Bottom right vertex
      final bottomRightVertex = Offset(bounds.right, bounds.bottom);

      final vertices = [topVertex, bottomLeftVertex, bottomRightVertex];

      return TriangleShape(
        vertices: vertices,
        center: center,
        bounds: bounds,
      );
    }

    // Handle result for custom drawing
    if (_currentMode == DrawingShape.custom) {
      if (_vertices.length < 2) return null;

      // Calculate bounds from all path points
      double minX = _vertices.first.dx;
      double maxX = _vertices.first.dx;
      double minY = _vertices.first.dy;
      double maxY = _vertices.first.dy;

      for (final point in _vertices) {
        minX = min(minX, point.dx);
        maxX = max(maxX, point.dx);
        minY = min(minY, point.dy);
        maxY = max(maxY, point.dy);
      }

      final bounds = Rect.fromLTRB(minX, minY, maxX, maxY);
      final center = bounds.center;

      return CustomShape(
        vertices: List.from(_vertices),
        center: center,
        bounds: bounds,
      );
    }

    return null;
  }

  /// Clears the current drawing and resets related state variables.
  void _clearDrawing() {
    setState(() {
      _startPoint = null;
      _currentPoint = null;
      _isDrawing = false;
      _lastResult = null;
      _vertices.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isNone = _currentMode == DrawingShape.none;
    final width = isNone ? null : context.width;
    final height = isNone ? null : context.height;

    return SizedBox(
      width: width,
      height: height,
      child: isNone
          ? null
          : GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: CustomPaint(
                painter: DrawingPainter(
                  startPoint: _startPoint,
                  currentPoint: _currentPoint,
                  isDrawing: _isDrawing,
                  mode: _currentMode,
                  color: widget.drawingColor,
                  strokeWidth: widget.strokeWidth,
                  lastResult: _lastResult,
                  vertices: _vertices,
                ),
                size: Size.infinite,
              ),
            ),
    );
  }
}

/// A custom painter that renders user-drawn shapes (circles or rectangles)
/// and optionally shows the last completed drawing.
class DrawingPainter extends CustomPainter {
  /// Creates a [DrawingPainter] for rendering a shape being drawn
  /// and optionally displaying the last drawn shape.
  DrawingPainter({
    required this.startPoint,
    required this.currentPoint,
    required this.isDrawing,
    required this.mode,
    required this.color,
    required this.strokeWidth,
    this.lastResult,
    this.vertices = const [],
  });

  /// The starting point of the current drag gesture.
  final Offset? startPoint;

  /// The current position of the user's pointer during a drag.
  final Offset? currentPoint;

  /// Whether the user is currently drawing.
  final bool isDrawing;

  /// The drawing mode: [DrawingShape.circle] or [DrawingShape.rectangle].
  final DrawingShape mode;

  /// The color used to draw shapes.
  final Color color;

  /// The stroke width for the shape outlines.
  final double strokeWidth;

  /// The most recently completed drawing result, if available.
  final DrawnShape? lastResult;

  /// Points for custom drawing.
  final List<Offset> vertices;

  @override
  void paint(Canvas canvas, Size size) {
    // Paint configuration for current drawing.
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // Draw the last completed shape, if any, with reduced opacity.
    if (lastResult != null && !isDrawing) {
      final completedPaint = Paint()
        ..color = color.withValues(alpha: 0.6)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke;

      switch (lastResult!) {
        case CircleShape(center: final center, radius: final radius):
          canvas.drawCircle(center, radius, completedPaint);
        case RectangleShape(bounds: final bounds):
          canvas.drawRect(bounds, completedPaint);
        case TriangleShape(vertices: final vertices):
          _drawTriangle(canvas, vertices, completedPaint);
        case CustomShape(vertices: final vertices):
          _drawCustomShape(canvas, vertices, completedPaint);
      }
    }

    // Draw the current shape being drawn by the user.
    if (isDrawing && startPoint != null && currentPoint != null) {
      if (mode == DrawingShape.circle) {
        final center = Offset(
          (startPoint!.dx + currentPoint!.dx) / 2,
          (startPoint!.dy + currentPoint!.dy) / 2,
        );
        final dx = currentPoint!.dx - startPoint!.dx;
        final dy = currentPoint!.dy - startPoint!.dy;
        final radius = sqrt((dx * dx + dy * dy)) / 2;

        canvas.drawCircle(center, radius, paint);
        return;
      }

      if (mode == DrawingShape.rectangle) {
        final rect = Rect.fromPoints(startPoint!, currentPoint!);
        canvas.drawRect(rect, paint);
        return;
      }

      if (mode == DrawingShape.triangle) {
        // Draw triangle during drawing
        final bounds = Rect.fromPoints(startPoint!, currentPoint!);
        final center = bounds.center;

        // Calculate triangle vertices for an isosceles triangle
        final topVertex = Offset(center.dx, bounds.top);
        final bottomLeftVertex = Offset(bounds.left, bounds.bottom);
        final bottomRightVertex = Offset(bounds.right, bounds.bottom);

        final vertices = [topVertex, bottomLeftVertex, bottomRightVertex];
        _drawTriangle(canvas, vertices, paint);
        return;
      }

      if (mode == DrawingShape.custom) {
        _drawCustomShape(canvas, vertices, paint);
      }
    }
  }

  /// Helper method to draw a triangle given its vertices.
  void _drawTriangle(Canvas canvas, List<Offset> vertices, Paint paint) {
    if (vertices.length != 3) return;

    final path = Path();
    path.moveTo(vertices[0].dx, vertices[0].dy);
    path.lineTo(vertices[1].dx, vertices[1].dy);
    path.lineTo(vertices[2].dx, vertices[2].dy);
    path.close();

    canvas.drawPath(path, paint);
  }

  /// Helper method to draw a custom shape from the given its offsets.
  void _drawCustomShape(Canvas canvas, List<Offset> vertices, Paint paint) {
    if (vertices.length < 2) return;

    final path = Path();

    path.moveTo(vertices[0].dx, vertices[0].dy);

    for (int i = 1; i < vertices.length; i++) {
      path.lineTo(vertices[i].dx, vertices[i].dy);
    }

    path.close();

    canvas.drawPath(path, paint);
  }

  /// Always repaints for simplicity; override with smarter logic if needed.
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}
