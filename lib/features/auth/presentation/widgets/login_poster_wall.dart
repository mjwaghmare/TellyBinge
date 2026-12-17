import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/poster_wall.dart';

/// [PosterWall] preloaded with the backdrop poster set.
class LoginPosterWall extends StatelessWidget {
  const LoginPosterWall({super.key});

  @override
  Widget build(BuildContext context) =>
      const PosterWall(posterPaths: AppAssets.backdropPosters);
}
