import 'package:amarislam/features/content/content_repository.dart';
import 'package:amarislam/features/explore/video_gateway.dart';
import 'package:amarislam/features/explore/videos.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class VideoTile extends StatelessWidget {
  const VideoTile({
    super.key,
    required this.video,
    required this.onTap,
    this.saved = false,
  });

  final Video video;
  final VoidCallback onTap;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 120,
                height: 68,
                child: ExcludeSemantics(
                  child: Get.find<VideoGateway>().thumbnail(video.youtubeId),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pick(video.title, language),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    video.channel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (saved) Icon(Icons.favorite, semanticLabel: 'saved'.tr),
          ],
        ),
      ),
    );
  }
}
