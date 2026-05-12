import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';
import 'package:mahar_dairy_farm/admin/Widget/customRoundButton.dart';
import 'package:mahar_dairy_farm/admin/Widget/textFieldWidget1.dart';
import 'package:provider/provider.dart';
import 'package:simple_toast_message/simple_toast.dart';

import '../../../Functions/customDatePicker.dart';
import '../../../Providers/FeedProviders/feed_provider.dart';

class feedEntryPage extends StatefulWidget {
  String? id;
  feedEntryPage({super.key, this.id});

  @override
  State<feedEntryPage> createState() => _feedEntryPageState();
}

class _feedEntryPageState extends State<feedEntryPage> {
  DateTime? pickedDate;
  TextEditingController wanda = TextEditingController();
  TextEditingController purchasedPrice = TextEditingController();
  TextEditingController breadType = TextEditingController();

  // List<String> tagIDList = ["1", "2", "3", "4"];
  String? dropDownItem;
  String animalIdDropDownValue = "1";
  DateTime selectedDate = DateTime.now();

  TextEditingController datepiker = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double header4 = size.header4;
    double paragraph = size.paragraph;

    final isLoading = Provider.of<FeedProvider>(context).isLoading;
    // print(widget.id);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: darkGreenColor,
        foregroundColor: whiteColor,
        centerTitle: true,
        title: Text1(
          fontColor: whiteColor,
          fontSize: header4,
          text: "Add Feed Inventory",
        ),
      ),
      body: Material(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: paragraph / 3),
              customForm(),
              customRoundedButton(
                loading: isLoading,
                title: "Add Feed",
                on_Tap: () async {
                  FocusScope.of(context).unfocus();
                  if (wanda.text == '') {
                    SimpleToast.showErrorToast(
                      context,
                      "Alert",
                      "Please Enter Feed Amount",
                    );
                  } else {
                    datepiker.text = DateFormat(
                      "EEE MMM dd yyyy",
                    ).format(selectedDate);
                    await Provider.of<FeedProvider>(
                      context,
                      listen: false,
                    ).addFeedInventory(
                      feedAmount: double.parse(wanda.text),
                      context: context,
                      Date: datepiker.text.toString(),
                    );
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Form for Data Entry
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
            customTextFormField("Wanda", Icons.grass),
            TextFieldWidget1(
              keyboardtype: TextInputType.number,
              widgetcontroller: wanda,
              fieldName: "Wanda-(kg)",
              isPasswordField: false,
            ),
            SizedBox(height: paragraph),
            // customTextFormField("Date", CupertinoIcons.calendar),
            // dateContainer(),
            // const SizedBox(
            //   height: 30,
            // ),
          ],
        ),
      ),
    );
  }

  //Custom Date Container
  Widget dateContainer() {
    final size = ScreenSize(context);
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
        padding: const EdgeInsets.all(10),
        width: double.infinity,
        height: screenHeight / 10,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.92),
          border: Border.all(color: CupertinoColors.systemGrey, width: 1),
          borderRadius: BorderRadius.circular(5),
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
              fontSize: 14,
              text: DateFormat("dd / MM / yyyy").format(selectedDate),
            ),
            Icon(CupertinoIcons.calendar, color: darkGreenColor),
          ],
        ),
      ),
    );
  }

  //custom Text Form for Input entry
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
}
