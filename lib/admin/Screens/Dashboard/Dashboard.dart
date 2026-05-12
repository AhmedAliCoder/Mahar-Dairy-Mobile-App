import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Providers/user_detail.dart';
import 'package:mahar_dairy_farm/admin/ReuseableWidgets/dairy_form_detail.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/AnimalRecord/animalRecord.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/VacinationScreen/vacination_record.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/VendorList/createVendor.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/WorkerRegistration/worker_task.dart';
import 'package:mahar_dairy_farm/admin/Screens/AdminScreen/WorkerRegistration/workers_record.dart';
import 'package:mahar_dairy_farm/admin/Screens/Dashboard/adminDashboard/adminDashboard.dart';
import 'package:mahar_dairy_farm/admin/Screens/Dashboard/workerDashboard/workerDashboard.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';
import 'package:mahar_dairy_farm/admin/Widget/my_drawer.dart';
import 'package:provider/provider.dart';

import '../AdminScreen/DailyRecord/daily_record_screen.dart';
import '../AdminScreen/FeedEntry/feed_record.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int? iconIndex = 0;
  String role = "1";

  final List<Widget> _navigationItems = [
    const Icon(Icons.home, size: 30, color: Colors.white),
    const Icon(Icons.info, size: 30, color: Colors.white),
    const Icon(Icons.task_alt, size: 30, color: Colors.white),
  ];

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double header1 = size.header1;
    return PopScope(
      canPop: false,
      child: Scaffold(
        drawer: const MyDrawer(),
        resizeToAvoidBottomInset: true,
        backgroundColor: Colors.grey.shade100,
        body:
            iconIndex == 0
                ? LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: darkGreenColor,
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(20),
                                  bottomRight: Radius.circular(20),
                                ),
                              ),
                              height: header1 * 8,
                              width: MediaQuery.of(context).size.width,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: header1 * .45,
                                  right: header1 * .45,
                                  top: header1 * .25,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        InkWell(
                                          onTap: () {
                                            Scaffold.of(context).openDrawer();
                                          },
                                          child: const CircleAvatar(
                                            backgroundImage: AssetImage(
                                              "assets/farmWorker.png",
                                            ),
                                            radius: 30,
                                          ),
                                        ),
                                        SizedBox(width: header1 * .02),
                                        Padding(
                                          padding: EdgeInsets.only(
                                            left: header1 * 2,
                                            right: header1 * 2,
                                            top: header1 * 2,
                                          ),
                                          child: Column(
                                            children: [
                                              Text1(
                                                fontColor: whiteColor,
                                                fontSize: header1,
                                                text: "Welcome",
                                              ),
                                              Consumer<UserDetail>(
                                                builder:
                                                    (context, value, child) =>
                                                        Text1(
                                                          fontColor: whiteColor,
                                                          fontSize: header1,
                                                          text:
                                                              value.name
                                                                  .toString(),
                                                        ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.notifications,
                                          size: header1 * 1.5,
                                          color: whiteColor,
                                        ),
                                        SizedBox(width: header1 / 1.25),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            pageBodyContainer(),
                            SizedBox(height: header1 / 8),
                            pageHeaderContainer(),
                          ],
                        ),
                      ),
                    );
                  },
                )
                : iconIndex == 1
                ? const DairyFormDetail()
                : const WorkerTask(),
        bottomNavigationBar: CurvedNavigationBar(
          items: _navigationItems,
          backgroundColor: Colors.grey.shade100,
          color: darkGreenColor,
          animationDuration: const Duration(milliseconds: 300),
          onTap: (value) {
            iconIndex = value;
            setState(() {});
          },
        ),
      ),
    );
  }

  Widget pageHeaderContainer() {
    final size = ScreenSize(context);
    double header1 = size.header1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        height: header1 * 8,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: greyGreenColor,
              blurRadius: 6,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: gridButtons(),
      ),
    );
  }

  Widget gridButtons() {
    return role == "1"
        ? const AdminDashboardButtons()
        : const WorkerDashboardButtons();
  }

  Widget pageBodyContainer() {
    final size = ScreenSize(context);
    double header1 = size.header1;
    double paragraph = size.paragraph;
    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.all(paragraph),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(paragraph),
                boxShadow: [
                  BoxShadow(
                    color: greyGreenColor,
                    blurRadius: 8,
                    offset: const Offset(2, 2),
                  ),
                ],
              ),
            ),
            SizedBox(height: header1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  children: [
                    viewContainer(
                      "Animal",
                      "assets/cow.png",
                      const AnimalRecord(),
                    ),
                    SizedBox(height: paragraph),
                    viewContainer(
                      "Daily Record",
                      "dairyfarm.png",
                      const DailyRecordScreen(),
                    ),
                  ],
                ),
                Column(
                  children: [
                    viewContainer(
                      "Medical Record",
                      "assets/medical.png",
                      const VacinationRecord(),
                    ),
                    SizedBox(height: paragraph),
                    viewContainer(
                      "Workers",
                      "assets/farmWorker.png",
                      const WorkersRecord(),
                    ),
                  ],
                ),
                Column(
                  children: [
                    viewContainer(
                      "Vendor List",
                      "assets/vendorShop.png",
                      const VendorList(),
                    ),
                    SizedBox(height: paragraph),
                    viewContainer(
                      "Wanda(kg)",
                      "assets/feed.png",
                      const FeedRecord(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  //Wrap Circle Container and Label
  Widget wrapCircleContainer(String text, label) {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;
    return Container(
      margin: EdgeInsets.symmetric(
        vertical: paragraph / 2,
        horizontal: paragraph / 12,
      ),
      padding: EdgeInsets.symmetric(horizontal: paragraph),
      child: Column(
        children: [
          circleContainer(text),
          const SizedBox(height: 2),
          Text1(fontColor: lightBlackColor, fontSize: paragraph, text: label),
        ],
      ),
    );
  }

  //Circle Container
  Widget circleContainer(String text) {
    final size = ScreenSize(context);
    double header1 = size.header1;
    double paragraph = size.paragraph;
    return Container(
      width: header1 * 2,
      height: header1 * 2,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(header1 * 4),
        boxShadow: [
          BoxShadow(
            color: greyGreenColor,
            offset: const Offset(2, 2),
            blurRadius: 2,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Text1(fontColor: blackColor, fontSize: paragraph, text: text),
      ),
    );
  }

  //ViewContainer
  Widget viewContainer(String text, iconPath, Widget widget) {
    final size = ScreenSize(context);
    double header1 = size.header1;
    double paragraph = size.paragraph;
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => widget),
        );
      },
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            width: header1 * 5,
            height: header1 * 5,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(paragraph),
              boxShadow: [
                BoxShadow(
                  color: greyGreenColor,
                  offset: const Offset(2, 2),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Center(child: Image(image: AssetImage(iconPath), width: 40)),
          ),
          Text1(fontColor: lightBlackColor, fontSize: 10, text: text),
        ],
      ),
    );
  }
}
