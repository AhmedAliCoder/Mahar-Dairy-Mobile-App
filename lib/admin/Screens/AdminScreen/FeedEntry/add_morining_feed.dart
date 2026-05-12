import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Functions/customDatePicker.dart';
import 'package:mahar_dairy_farm/admin/Providers/FeedProviders/feed_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/user_detail.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';
import 'package:mahar_dairy_farm/admin/Widget/customRoundButton.dart';
import 'package:mahar_dairy_farm/admin/Widget/textFieldWidget1.dart';
import 'package:provider/provider.dart';

class AddMorningFeed extends StatefulWidget {
  //String id = '';
  const AddMorningFeed({super.key});

  @override
  State<AddMorningFeed> createState() => _AddMorningFeedState();
}

class _AddMorningFeedState extends State<AddMorningFeed> {
  DateTime? pickedDate;
  TextEditingController cowId = TextEditingController();
  TextEditingController datepiker = TextEditingController();
  TextEditingController morning = TextEditingController();
  DateTime selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double header4 = size.header4;
    double paragraph = size.paragraph;

    final isLoading = Provider.of<FeedProvider>(context).isLoading;
    // cowId.text = widget.id;

    // final provider = Provider.of<AnimalRegistratinProvider>(context);
    String token =
        Provider.of<UserDetail>(context, listen: false).token.toString();
    if (kDebugMode) {
      print("Token $token");
    }
    return Scaffold(
      appBar: AppBar(
        title: Text1(
          fontColor: whiteColor,
          fontSize: header4,
          text: "Add Morning Feed",
        ),
        centerTitle: true,
        foregroundColor: whiteColor,
        backgroundColor: darkGreenColor,
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(top: 20, right: 8, left: 8),
          child: Column(
            children: [
              SizedBox(height: paragraph / 6),
              customForm(),
              SizedBox(height: paragraph / 2),
              customRoundedButton(
                loading: isLoading,
                title: "Add feed",
                on_Tap: () async {
                  FocusScope.of(context).unfocus();
                  datepiker.text = DateFormat(
                    "EEE MMM dd yyyy",
                  ).format(selectedDate);
                  print(pickedDate);
                  await Provider.of<FeedProvider>(
                    context,
                    listen: false,
                  ).sendMorningFeedData(
                    cowId: "",
                    context: context,
                    date: datepiker.text,
                    morning: morning.text,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget customForm() {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;

    return Padding(
      padding: EdgeInsets.all(paragraph / 6),
      child: Form(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // customTextFormField("Cow ID", CupertinoIcons.tag_fill),
            // TextFieldWidget1(
            //   isReadOnly: true,
            //   widgetcontroller: cowId,
            //   fieldName: "Cow Id",
            //   isPasswordField: false,
            // ),
            SizedBox(height: paragraph),
            customTextFormField("Date", CupertinoIcons.calendar),
            dateContainer(),
            SizedBox(height: paragraph),
            customTextFormField("Morning feed", CupertinoIcons.calendar),
            TextFieldWidget1(
              keyboardtype: TextInputType.number,
              widgetcontroller: morning,
              fieldName: "Add Feed(5kg)",
              isPasswordField: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget customTextFormField(String text, IconData customIcon) {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;

    return Wrap(
      alignment: WrapAlignment.start,
      runAlignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        Icon(customIcon, color: darkGreenColor),
        Text1(fontColor: blackColor, fontSize: paragraph, text: text),
      ],
    );
  }

  Widget dateContainer() {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;
    double screenHeight = size.height;
    double screenWidth = size.width;

    return InkWell(
      onTap: () async {
        pickedDate = await customDatePicker(context, selectedDate);
        if (pickedDate != null) {
          setState(() {
            selectedDate = pickedDate as DateTime;
          });
        }
      },
      child: Container(
        padding: EdgeInsets.all(paragraph - 7),
        width: screenWidth,
        height: screenHeight / 14,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          border: Border.all(color: CupertinoColors.systemGrey, width: 1),
          borderRadius: BorderRadius.circular(paragraph - 10),
          boxShadow: const [
            BoxShadow(
              color: CupertinoColors.systemGrey3,
              offset: Offset(0, 2),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text1(
              fontColor: blackColor,
              fontSize: paragraph - 3,
              text: DateFormat("EEE MMM dd yyyy").format(selectedDate),
            ),
            Icon(CupertinoIcons.calendar, color: darkGreenColor),
          ],
        ),
      ),
    );
  }
}
