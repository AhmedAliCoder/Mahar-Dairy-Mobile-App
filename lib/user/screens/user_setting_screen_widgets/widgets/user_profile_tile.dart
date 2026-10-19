import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class TUserProfileTile extends StatefulWidget {
  const TUserProfileTile({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  State<TUserProfileTile> createState() => _TUserProfileTileState();
}

class _TUserProfileTileState extends State<TUserProfileTile> {
  late final Future<UserModel> _profileFuture =
      AuthenticationRepository.instance.getCurrentUser();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          const CircleAvatar(radius: 25, child: Icon(Icons.person)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder<UserModel>(
                  future: _profileFuture,
                  builder: (context, snapshot) {
                    final user = snapshot.data;
                    final name =
                        snapshot.hasError
                            ? 'Profile unavailable'
                            : user?.fullName.isNotEmpty == true
                            ? user!.fullName
                            : snapshot.connectionState == ConnectionState.done
                            ? 'Name not provided'
                            : 'Loading profile...';
                    final email = user?.email ?? '';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: Theme.of(context).textTheme.headlineSmall!
                              .apply(color: TColors.white),
                        ),
                        if (snapshot.hasError)
                          Text(
                            'Could not load account details',
                            style: Theme.of(context).textTheme.bodySmall!.apply(
                              color: TColors.textWhite,
                            ),
                          )
                        else if (email.isNotEmpty)
                          Text(
                            email,
                            style: Theme.of(context).textTheme.bodySmall!.apply(
                              color: TColors.textWhite,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: widget.onPressed,
            tooltip: 'View account details',
            icon: const Icon(
              Icons.account_circle_outlined,
              color: TColors.white,
            ),
          ),
        ],
      ),
    );
  }
}
