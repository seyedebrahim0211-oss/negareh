import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/templates.dart';
import 'layer_views.dart';

class TemplatePreview extends StatelessWidget {
  final TemplateDef template;
  final Uint8List? image;
  final double aspect;
  const TemplatePreview(this.template, {super.key, this.image, this.aspect = 1});

  @override
  Widget build(BuildContext context) {
    const width = 320.0;
    final height = width / aspect;
    return Semantics(
      button: true,
      label: template.name,
      child: ExcludeSemantics(child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          Expanded(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(colors: template.preview,
              begin: Alignment.topRight, end: Alignment.bottomLeft)),
            child: Center(child: FittedBox(fit: BoxFit.contain, child: SizedBox(
              width: width, height: height,
              child: Stack(children: [
                if (image != null) Positioned.fill(child: Image.memory(image!, cacheWidth: 192, fit: BoxFit.cover)),
                for (final layer in template.build())
                  Positioned(left: layer.pos.dx * width, top: layer.pos.dy * height,
                    child: FractionalTranslation(translation: const Offset(-.5, -.5),
                      child: Transform.rotate(angle: layer.rotation, child: layerView(layer, width)))),
              ]),
            ))),
          )),
          Text(template.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      )),
    );
  }
}
