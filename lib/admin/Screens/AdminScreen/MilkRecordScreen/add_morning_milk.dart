import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Functions/customDatePicker.dart';
import 'package:mahar_dairy_farm/admin/Providers/FeedProviders/feed_provider.dart';
import 'package:mahar_dairy_farm/admin/Providers/MilkProviders/milk_provider.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';
import 'package:mahar_dairy_farm/admin/Widget/customRoundButton.dart';
import 'package:mahar_dairy_farm/admin/Widget/textFieldWidget1.dart';
import 'package:provider/provider.dart';
import 'package:simple_toast_message/simple_toast.dart';

class AddMorningMilk extends StatefulWidget {
  String id = '';
  AddMorningMilk({super.key, required this.id});

  @override
  State<AddMorningMilk> createState() => _AddMorningMilkState();
}

class _AddMorningMilkState extends State<AddMorningMilk> {
  DateTime? pickedDate;
  TextEditingController cowId = TextEditingController();
  TextEditingController datepiker = TextEditingController();
  TextEditingController morning = TextEditingController();
  TextEditingController morningfeed = TextEditingController();
  DateTime selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double header4 = size.header4;
    double paragraph = size.paragraph;

    final isLoading = Provider.of<MilkProvider>(context).isLoading;
    cowId.text = widget.id;

    return Scaffold(
      appBar: AppBar(
        title: Text1(
          fontColor: whiteColor,
          fontSize: header4,
          text: "Add Morning Record",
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
              // Text1(
              //   fontColor: darkGreenColor,
              //   fontSize: paragraph,
              //   text: "Add Morning Milk",
              // ),
              SizedBox(height: paragraph / 6),
              customForm(),
              SizedBox(height: paragraph / 2),
              customRoundedButton(
                loading: isLoading,
                title: "Add Record",
                on_Tap: () async {
                  datepiker.text = DateFormat(
                    "EEE MMM dd yyyy",
                  ).format(selectedDate);
                  if (morningfeed.text.isNotEmpty && morning.text.isNotEmpty) {
                    await Provider.of<MilkProvider>(
                      context,
                      listen: false,
                    ).sendMorningMilkData(
                      cowId: cowId.text,
                      date: datepiker.text,
                      morning: morning.text,
                      context: context,
                    );
                    await Provider.of<FeedProvider>(
                      context,
                      listen: false,
                    ).sendMorningFeedData(
                      cowId: cowId.text,
                      date: datepiker.text,
                      morning: morningfeed.text,
                      context: context,
                    );
                    Navigator.pop(context);
                  } else {
                    SimpleToast.showErrorToast(
                      context,
                      "Field Entry Error",
                      "Please Enter all field",
                    );
                  }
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
    double header6 = size.header6;
    double paragraph = size.paragraph;

    return Padding(
      padding: EdgeInsets.all(paragraph / 6),
      child: Form(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: paragraph),

            Wrap(
              alignment: WrapAlignment.start,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.start,
              children: [
                const Icon(Icons.calendar_month),
                Text1(fontColor: blackColor, fontSize: header6, text: "Date"),
              ],
            ),
            dateContainer(),
            SizedBox(height: paragraph),
            customTextFormField("Morning Milk", "lib/assets/milk.png"),
            TextFieldWidget1(
              keyboardtype: TextInputType.number,
              widgetcontroller: morning,
              fieldName: "Add Milk(5kg)",
              isPasswordField: false,
            ),
            SizedBox(height: paragraph),
            customTextFormField("Morning Feed", "lib/assets/feed.png"),
            TextFieldWidget1(
              keyboardtype: TextInputType.number,
              widgetcontroller: morningfeed,
              fieldName: "Add Feed(5kg)",
              isPasswordField: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget customTextFormField(String text, String customIcon) {
    final size = ScreenSize(context);
    double header6 = size.header6;

    return Wrap(
      alignment: WrapAlignment.start,
      runAlignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        Image.asset(customIcon, width: 20),
        Text1(fontColor: blackColor, fontSize: header6, text: text),
      ],
    );
  }

  Widget dateContainer() {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;
    double screenHeight = size.height;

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
        width: double.infinity,
        height: screenHeight / 10,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          border: Border.all(color: CupertinoColors.systemGrey, width: 1),
          borderRadius: BorderRadius.circular(10),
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
              fontColor: Colors.black,
              fontSize: paragraph,
              text: DateFormat("EEE MMM dd yyyy").format(selectedDate),
            ),
            Icon(CupertinoIcons.calendar, color: darkGreenColor),
          ],
        ),
      ),
    );
  }

  //custom Text Form for Input entry
}
