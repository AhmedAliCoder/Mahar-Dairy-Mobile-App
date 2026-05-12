import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/Class/colorPallete.dart';
import 'package:mahar_dairy_farm/admin/Class/textSizing.dart';
import 'package:mahar_dairy_farm/admin/Widget/Text1.dart';
import 'package:mahar_dairy_farm/admin/Widget/textFieldWidget1.dart';

class workerRegistrationPage extends StatefulWidget {
  const workerRegistrationPage({super.key});

  @override
  State<workerRegistrationPage> createState() => _workerRegistrationPageState();
}

class _workerRegistrationPageState extends State<workerRegistrationPage> {
  TextEditingController fullName = TextEditingController();
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final size = ScreenSize(context);
    double paragraph = size.paragraph;
    return Material(
      color: Colors.white,
      child: SingleChildScrollView(
        child: Column(
          children: [
            Text1(
              fontColor: darkGreenColor,
              fontSize: paragraph,
              text: "Register Worker",
            ),
            SizedBox(height: paragraph / 6),
            customForm(),
          ],
        ),
      ),
    );
  }

  // Form for Data Entry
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
            customTextFormField("Full Name", Icons.person),
            TextFieldWidget1(
              widgetcontroller: fullName,
              fieldName: "Full Name(Azhar Ali)",
              isPasswordField: false,
            ),
            SizedBox(height: paragraph),
            customTextFormField("Email", Icons.email),
            TextFieldWidget1(
              widgetcontroller: email,
              fieldName: "Email(azhar@gmail.com)",
              isPasswordField: false,
            ),
            SizedBox(height: paragraph),
            customTextFormField("Password", Icons.lock),
            TextFieldWidget1(
              widgetcontroller: password,
              fieldName: "Password",
              isPasswordField: true,
            ),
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
