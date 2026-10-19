import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/authentication/user/models/user_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/profile/widgets/profile_menu.dart';
import 'package:mahar_dairy_farm/common/widgets/text/section_heading.dart';
import 'package:mahar_dairy_farm/data/repositeries/authentication_repositories.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserModel> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = AuthenticationRepository.instance.getCurrentUser();
  }

  void _retry() {
    setState(() {
      _profileFuture = AuthenticationRepository.instance.getCurrentUser();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TAppBar(showBackArrow: true, title: 'Profile'),
      body: FutureBuilder<UserModel>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(TSizes.defaultSpace),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Could not load your profile: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final user = snapshot.requireData;
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    child: Text(_initials(user.fullName)),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  Text(
                    user.fullName.isEmpty ? 'Name not provided' : user.fullName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const Divider(),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const TSectionHeading(
                    title: 'Profile Information',
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  TProfileMenu(
                    title: 'Name',
                    value: _valueOrUnavailable(user.fullName),
                  ),
                  TProfileMenu(
                    title: 'Username',
                    value: _valueOrUnavailable(user.username),
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const Divider(),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  const TSectionHeading(
                    title: 'Account Information',
                    showActionButton: false,
                  ),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  TProfileMenu(
                    title: 'User ID',
                    value: _valueOrUnavailable(user.id),
                    icon: null,
                  ),
                  TProfileMenu(
                    title: 'E-mail',
                    value: _valueOrUnavailable(user.email),
                  ),
                  TProfileMenu(
                    title: 'Phone Number',
                    value: _valueOrUnavailable(user.phoneNumber),
                  ),
                  TProfileMenu(
                    title: 'Email verification',
                    value: user.emailVerified ? 'Verified' : 'Not verified',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _initials(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final initials = words.take(2).map((word) => word[0].toUpperCase()).join();
    return initials.isEmpty ? '?' : initials;
  }

  String _valueOrUnavailable(String value) =>
      value.trim().isEmpty ? 'Not provided' : value;
}
