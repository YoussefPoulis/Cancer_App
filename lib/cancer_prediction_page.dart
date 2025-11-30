import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:cancer_app/HttpUtils.dart';
import 'package:http_parser/http_parser.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:file_picker/file_picker.dart';
import 'dashboard_page.dart';
import 'package:pdf/pdf.dart'; // <<-- ADD THIS
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hugging_face_chat_gradio/hugging_face_chat_gradio.dart';
import 'dart:convert';
import 'dart:io';

class CancerPredictionPage extends StatefulWidget {
  final VoidCallback toggleTheme;
  final bool isDarkMode;
  const CancerPredictionPage({
    Key? key,
    required this.toggleTheme,
    required this.isDarkMode,
  }) : super(key: key);

  @override
  _CancerPredictionPageState createState() => _CancerPredictionPageState();
}

class _CancerPredictionPageState extends State<CancerPredictionPage> {
  File? _image;
  String? _prediction;
  String? _subclassPrediction;
  double? _mainConfidence;
  double? _subclassConfidence;
  final picker = ImagePicker();
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _batchResults = [];

  Future pickImageFromGallery() async {
    try {
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          _image = File(pickedFile.path);
          _prediction = null;
          _subclassPrediction = null;
        });
        await uploadImage(_image!);
      }
    } catch (e) {
      print("Error picking image: $e");
    }
  }

  /// 🔄 Batch Prediction Mode – upload multiple images and show results
  Future pickMultipleImages() async {
    try {
      final List<XFile> pickedFiles = await picker.pickMultiImage();
      if (pickedFiles.isEmpty) return;

      setState(() {
        _batchResults.clear();
        _prediction = null;
        _subclassPrediction = null;
        _image = null;
      });

      for (final pickedFile in pickedFiles) {
        final file = File(pickedFile.path);
        final result = await uploadImageForBatch(file);
        if (result != null) {
          _batchResults.add(result);
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Batch prediction completed ✅")),
      );
    } catch (e) {
      print("Error picking multiple images: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<String> getSavePath(String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    return "${directory.path}/$fileName";
  }

  Future<void> captureImageFromCamera() async {
    try {
      final cameras = await availableCameras();
      final firstCamera = cameras.first;

      final image = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TakePictureScreen(camera: firstCamera),
        ),
      );

      if (image != null) {
        setState(() {
          _image = File(image.path);
          _prediction = null;
          _subclassPrediction = null;
        });
        await uploadImage(_image!);
      }
    } catch (e) {
      print("Error capturing image: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Camera error: $e")));
    }
  }

  // Future<void> uploadImage(File imageFile, {bool addToHistory = false}) async {
  //   try {
  //     // Replace <YOUR-HF-SPACE> with your actual Hugging Face Space URL
  //     final uri = Uri.parse(
  //       "https://YoussefMagdy1-Cancer_backend.hf.space/run/predict",
  //     );
  //     print(" uri : $uri");
  //     // Convert image to base64
  //     final bytes = await imageFile.readAsBytes();
  //     final base64Image = base64Encode(bytes);
  //     // Create request body
  //     final body = jsonEncode({
  //       "data": [base64Image],
  //     });
  //     // Send POST request
  //     // final response = await http.post(
  //     //   uri,
  //     //   headers: {"Content-Type": "application/json"},
  //     //   body: body,
  //     // );

  //     http.Response response;
  //     if (imageFile != null) {
  //       response = await HttpUtils.uploadFileMultipart(
  //         imageFile,
  //         // field: 'image',
  //         field: 'img',
  //         multipartContentType: MediaType.parse(
  //           'image/${imageFile.path.split('.').last}',
  //         ),
  //         requestType: 'POST',
  //         path: '/posts',
  //         requestContentType: 'multipart/form-data',
  //       );
  //     }
  //     if (response.statusCode > 300) {
  //       throw Exception(response.body);
  //     }

  //     print("");
  //     if (response.statusCode == 200) {
  //       final jsonResp = jsonDecode(response.body);

  //       // The result is in jsonResp['data'][0] as a list of outputs
  //       final data = jsonResp["data"][0];

  //       // Update Flutter UI/state
  //       setState(() {
  //         _prediction = data[0]; // cancer type
  //         _subclassPrediction = data[1]; // subclass
  //         _mainConfidence = (data[2] as num).toDouble();
  //         _subclassConfidence = (data[3] as num?)?.toDouble();
  //       });

  //       if (addToHistory) {
  //         _history.add({
  //           "image": imageFile.path,
  //           "main": _prediction,
  //           "sub": _subclassPrediction,
  //           "main_conf": _mainConfidence,
  //           "sub_conf": _subclassConfidence,
  //           "date": DateTime.now().toIso8601String(),
  //         });
  //       }
  //     } else {
  //       setState(() {
  //         _prediction = "Upload failed: ${response.statusCode}";
  //       });
  //     }
  //   } catch (e) {
  //     setState(() {
  //       _prediction = "Upload error: $e";
  //     });
  //   }
  // }

  // Future<void> uploadImage(File imageFile) async {
  //   try {
  //     // Read the image as base64
  //     final bytes = await imageFile.readAsBytes();
  //     final base64Image = base64Encode(bytes);

  //     // Create a JSON body matching what the Space expects
  //     final body = jsonEncode({
  //       "data": [
  //         {
  //           "path": "data:image/jpeg;base64,$base64Image",
  //           "meta": {"_type": "gradio.FileData"},
  //         },
  //       ],
  //     });

  //     // Send the POST request
  //     final response = await http.post(
  //       Uri.parse(
  //         "https://youssefmagdy1-cancer-backend.hf.space/gradio_api/call/predict",
  //       ),
  //       headers: {"Content-Type": "application/json"},
  //       body: body,
  //     );

  //     // if (response.statusCode == 200) {
  //     //   print("✅ Upload successful!");
  //     //   print("Response: ${response.body}");

  //     //   final jsonResp = jsonDecode(response.body);

  //     //   // The result is in jsonResp['data'][0] as a list of outputs
  //     //   final data = jsonResp["data"][0];

  //     //   // Update Flutter UI/state
  //     //   setState(() {
  //     //     _prediction = data[0]; // cancer type
  //     //     _subclassPrediction = data[1]; // subclass
  //     //     _mainConfidence = (data[2] as num).toDouble();
  //     //     _subclassConfidence = (data[3] as num?)?.toDouble();
  //     //   });

  //     //   // if (addToHistory) {
  //     //   //   _history.add({
  //     //   //     "image": imageFile.path,
  //     //   //     "main": _prediction,
  //     //   //     "sub": _subclassPrediction,
  //     //   //     "main_conf": _mainConfidence,
  //     //   //     "sub_conf": _subclassConfidence,
  //     //   //     "date": DateTime.now().toIso8601String(),
  //     //   //   });
  //     // } else {
  //     //   print("❌ Failed: ${response.statusCode} - ${response.body}");
  //     // }
  //     if (response.statusCode == 200) {
  //       print("✅ Upload successful!");
  //       print("Response: ${response.body}");

  //       final jsonResp = jsonDecode(response.body);
  //       final eventId = jsonResp["event_id"];

  //       if (eventId != null) {
  //         // Poll the result endpoint
  //         final resultUrl =
  //             "https://youssefmagdy1-cancer-backend.hf.space/gradio_api/call/predict/$eventId";
  //         final resultResponse = await http.get(Uri.parse(resultUrl));

  //         if (resultResponse.statusCode == 200) {
  //           final resultData = jsonDecode(resultResponse.body);
  //           print("Result data: $resultData");

  //           final data = resultData["data"]; // direct result

  //           setState(() {
  //             _prediction = data[0];
  //             _subclassPrediction = data[1];
  //             _mainConfidence = (data[2] as num).toDouble();
  //             _subclassConfidence = (data[3] as num?)?.toDouble();
  //           });
  //         } else {
  //           print("Failed to fetch result: ${resultResponse.statusCode}");
  //         }
  //       } else {
  //         print("No event_id returned!");
  //       }
  //     }
  //   } catch (e) {
  //     print("Error: $e");
  //   }
  // }

  //
  Future<void> uploadImage(File imageFile) async {
    try {
      print("function call started");

      // 1️⃣ Read once and convert to base64
      final bytes = imageFile.readAsBytesSync(); // synchronous
      final ext = imageFile.path.split('.').last;
      final base64Image = base64Encode(bytes);

      // 2️⃣ Build payload for Gradio PIL image
      final bodyMap = {
        "data": ["data:image/$ext;base64,$base64Image"],
      };

      final bodyJson = jsonEncode(bodyMap);

      // 3️⃣ Send POST request to /predict
      final postResponse = await http.post(
        Uri.parse(
          "https://moheldamaty-cancerclassifiedbackend.hf.space/gradio_api/call/predict",
        ),
        headers: {"Content-Type": "application/json"},
        body: bodyJson,
      );

      if (postResponse.statusCode != 200) {
        print(
          "❌ POST failed: ${postResponse.statusCode} - ${postResponse.body}",
        );
        return;
      }

      final postJson = jsonDecode(postResponse.body);
      final eventId = postJson["event_id"];
      if (eventId == null) {
        print("❌ No event_id returned!");
        return;
      }

      // 4️⃣ Poll for the result
      final resultResponse = await http.get(
        Uri.parse(
          "https://moheldamaty-cancerclassifiedbackend.hf.space/gradio_api/call/predict/$eventId",
        ),
      );

      if (resultResponse.statusCode != 200) {
        print("❌ Failed to fetch result: ${resultResponse.statusCode}");
        return;
      }

      final fullText = resultResponse.body;
      print("📦 Raw SSE text: $fullText");

      // Extract the data line
      String? dataLine;
      for (final line in fullText.split('\n')) {
        if (line.startsWith("data: ")) {
          dataLine = line.substring("data: ".length).trim();
          break;
        }
      }

      if (dataLine == null) {
        print("❌ Could not find data line in SSE response");
        return;
      }

      final List decoded = jsonDecode(dataLine);
      print("🔍 Decoded prediction: $decoded");

      // Now you can use the predictions in your Flutter UI
      setState(() {
        _prediction = decoded[0];
        _subclassPrediction = decoded[1];
        _mainConfidence = (decoded[2] as num).toDouble();
        _subclassConfidence = decoded[3] == null
            ? null
            : (decoded[3] as num).toDouble();
      });
    } catch (e) {
      print("⚠️ Error: $e");
    }
  }

  //
  // String imageFileToBase64(File imageFile) {
  //   try {
  //     // Read the file as bytes synchronously
  //     final bytes = imageFile.readAsBytesSync();

  //     // Encode bytes to Base64 string
  //     final base64String = base64Encode(bytes);

  //     return base64String;
  //   } catch (e) {
  //     print("Error converting image to Base64: $e");
  //     return "";
  //   }
  // }

  // Future<void> uploadImage(File imageFile) async {
  //   final client = HuggingFaceChatGradioClient(
  //     baseUrl: 'https://moheldamaty-cancerclassifiedbackend.hf.space',

  //     /// https://chatBot.hf.space
  //     predictEndpoint: '/gradio_api/call/predict',

  //     /// /gradio_api/call/predict
  //   );
  //   try {
  //     print("function call started");
  //     // Read the image into bytes and encode as base64
  //     final bytes = await imageFile.readAsBytes();
  //     final base64Image = base64Encode(bytes);

  //     // Build the request payload using base64 string
  //     final bodyMap = {
  //       "data": [base64Image],
  //     };

  //     final bodyJson = jsonEncode(bodyMap);

  //     // Send POST request to your backend API
  //     final postResponse = await http.post(
  //       Uri.parse(
  //         "https://moheldamaty-cancerclassifiedbackend.hf.space/gradio_api/call/predict",
  //       ),
  //       headers: {"Content-Type": "application/json"},
  //       body: bodyJson,
  //     );

  //     if (postResponse.statusCode == 200) {
  //       print("✅ Upload successful!");
  //       print("Response: ${postResponse.body}");

  //       final postJson = jsonDecode(postResponse.body) as Map<String, dynamic>;
  //       final eventId = postJson["event_id"] as String?;
  //       if (eventId == null) {
  //         print("⚠️ No event_id returned!");
  //         return;
  //       }
  //     } else {
  //       print("shit");
  //     }
  //   } catch (e) {
  //     print('first Error: $e');
  //   }

  //   // try {
  //   //   final response = await client.sendMessage(imageFileToBase64(imageFile));
  //   //   print("response: $response");
  //   // } catch (e) {
  //   //   print('Error: $e');
  //   // }
  // }

  Future<Map<String, dynamic>?> uploadImageForBatch(File imageFile) async {
    await uploadImage(imageFile);
    // Return the last prediction added to _history
    return _history.isNotEmpty ? _history.last : null;
  }

  Future<void> exportHistoryCSV({
    bool single = false,
    Map<String, dynamic>? caseData,
  }) async {
    List<Map<String, dynamic>> exportData = single && caseData != null
        ? [caseData]
        : _history;

    String csv = "Date,Main Prediction,Subclass,Image(Base64)\n";

    for (var item in exportData) {
      String base64Image = "";
      try {
        final imageFile = File(item["image"]);
        if (imageFile.existsSync()) {
          final bytes = imageFile.readAsBytesSync();
          base64Image = base64Encode(bytes);
        } else {
          base64Image = "Image file not found";
        }
      } catch (e) {
        base64Image = "Error reading image: $e";
      }

      String safeMain = (item["main"] ?? "").replaceAll(",", ";");
      String safeSub = (item["sub"] ?? "").replaceAll(",", ";");

      csv += "${item["date"]},$safeMain,$safeSub,$base64Image\n";
    }

    // Save temporarily in app's documents folder
    final dir = await getApplicationDocumentsDirectory();
    final filePath =
        "${dir.path}/cancer_results_${DateTime.now().millisecondsSinceEpoch}.csv";
    final file = File(filePath);
    await file.writeAsString(csv);

    // Share the CSV so user can save it anywhere
    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Cancer Prediction Report (CSV)');

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("CSV generated and ready to share")));
  }

  Future<void> exportHistoryPDF({
    bool single = false,
    Map<String, dynamic>? caseData,
  }) async {
    final pdf = pw.Document();

    List<Map<String, dynamic>> exportData = single && caseData != null
        ? [caseData]
        : _history;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(level: 0, child: pw.Text("Cancer Prediction Report")),
          for (var item in exportData)
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text("Date: ${item["date"]}"),
                  pw.Text("Main Prediction: ${item["main"]}"),
                  pw.Text("Subclass: ${item["sub"]}"),
                  if (item["image"] != null && File(item["image"]).existsSync())
                    pw.Center(
                      child: pw.Image(
                        pw.MemoryImage(File(item["image"]).readAsBytesSync()),
                        height: 200,
                        width: 200,
                        fit: pw.BoxFit.cover,
                      ),
                    )
                  else
                    pw.Text("Image not found"),
                  pw.Divider(),
                ],
              ),
            ),
        ],
      ),
    );

    // Save temporarily in app's documents folder
    final dir = await getApplicationDocumentsDirectory();
    final filePath =
        "${dir.path}/cancer_results_${DateTime.now().millisecondsSinceEpoch}.pdf";
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    // Share the PDF so user can save it anywhere
    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Cancer Prediction Report');

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("PDF generated and ready to share")));
  }

  void openHistoryPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoryPage(
          history: _history,
          exportCSV: exportHistoryCSV,
          exportPDF: exportHistoryPDF,
        ),
      ),
    );
  }

  void openDashboard() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DashboardPage(history: _history)),
    );
  }

  /// ✅ Show How To Use Dialog
  void showHowToUseDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("How to Use the Cancer Classifier"),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                "📸 Step 1: Choose or Capture Image\n"
                "- Tap 'Pick from Gallery' to select an image.\n"
                "- Or tap 'Capture with Camera' to take a new photo.",
              ),
              SizedBox(height: 10),
              Text(
                "🤖 Step 2: View Prediction\n"
                "- The AI model analyzes the image.\n"
                "- You’ll see the main cancer type and subclass with confidence bars.",
              ),
              SizedBox(height: 10),
              Text(
                "🕓 Step 3: Check History\n"
                "- Tap the History icon in the top-right corner to see all your previous predictions.",
              ),
              SizedBox(height: 10),
              Text(
                "📊 Step 4: Dashboard\n"
                "- Tap the Dashboard icon to view statistics and insights about your past predictions.",
              ),
              SizedBox(height: 10),
              Text(
                "📁 Step 5: Export Results\n"
                "- You can export predictions as CSV or PDF files, with embedded cancer images.",
              ),
              SizedBox(height: 10),
              Text(
                "🌙 Step 6: Theme Mode\n"
                "- Toggle between Dark and Light modes from the AppBar.",
              ),
              SizedBox(height: 10),
              Text(
                "💡 Tip:\nYou can always revisit this guide anytime using the 'How to Use' button!",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Got it!"),
          ),
        ],
      ),
    );
  }

  /// 🧬 Show Cancer Types with Detailed Medical Info
  void showCancerTypesDialog() {
    final List<Map<String, String>> cancerInfo = [
      {
        "title": "Acute Lymphoblastic Leukemia (ALL)",
        "desc":
            "Peripheral blood smear slides (Microscopic). Subclasses: Benign, Early, Pre, Pro.",
        "img": "assets/images/leukemia.png",
        "info":
            "ALL is a type of blood cancer affecting white blood cells. It develops rapidly and is most common in children. Symptoms include fatigue, frequent infections, and bleeding. Diagnosis is usually done via blood tests and bone marrow biopsy.",
      },
      {
        "title": "Brain Cancer",
        "desc": "MRI images – Glioma, Meningioma, Pituitary Tumor.",
        "img": "assets/images/brain_cancer.png",
        "info":
            "Brain cancer involves abnormal cell growth in brain tissue. Common types include glioma and meningioma. Symptoms may include headaches, seizures, and difficulty with balance or vision. MRI and CT scans are standard diagnostic tools.",
      },
      {
        "title": "Breast Cancer",
        "desc": "Histopathological images – Benign and Malignant.",
        "img": "assets/images/breast_cancer.png",
        "info":
            "Breast cancer forms in breast cells, commonly in ducts or lobules. Symptoms include lumps or changes in breast shape. Diagnosed using mammograms, biopsies, and ultrasound. Subtypes vary by hormone receptor and HER2 status.",
      },
      {
        "title": "Cervical Cancer",
        "desc":
            "Microscopic images – Dyskeratotic, Koilocytotic, Metaplastic, Parabasal, Superficial-Intermediate.",
        "img": "assets/images/cervical_cancer.png",
        "info":
            "Cervical cancer arises from the cervix, often linked to HPV infection. Detected through Pap smears and HPV testing. Early detection offers excellent prognosis.",
      },
      {
        "title": "Kidney Cancer",
        "desc": "CT scans – Normal and Tumor.",
        "img": "assets/images/kidney_cancer.png",
        "info":
            "Renal cell carcinoma is the most common type. Symptoms may include blood in urine and side pain. Detected via CT or MRI scans, and confirmed through biopsy.",
      },
      {
        "title": "Colon Cancer",
        "desc": "Histopathological images – Adenocarcinoma and Benign Tissue.",
        "img": "assets/images/colon_cancer.png",
        "info":
            "Colon cancer starts in the large intestine lining. Early stages often have no symptoms. Screening via colonoscopy helps early detection.",
      },
      {
        "title": "Lung Cancer",
        "desc": "Histopathological images – Adenocarcinoma, Benign, SCC.",
        "img": "assets/images/lung_cancer.png",
        "info":
            "Lung cancer is often linked to smoking. Two major types: small cell and non-small cell lung cancer. Symptoms include coughing, chest pain, and fatigue. Detected via CT scans or biopsy.",
      },
      {
        "title": "Lymphoma",
        "desc": "Microscopic images – CLL, FL, MCL.",
        "img": "assets/images/lymphoma.png",
        "info":
            "Lymphoma is cancer of the lymphatic system. Divided into Hodgkin and Non-Hodgkin types. Symptoms include swollen lymph nodes, fever, and night sweats.",
      },
      {
        "title": "Oral Cancer",
        "desc": "Tissue samples – Normal and Squamous Cell Carcinoma.",
        "img": "assets/images/oral_cancer.png",
        "info":
            "Affects mouth, lips, or tongue. Risk factors include tobacco and alcohol use. Symptoms: mouth sores, pain, and difficulty swallowing.",
      },
      {
        "title": "Skin Cancer",
        "desc": "Dermatoscopic images – 15 categories including melanoma.",
        "img": "assets/images/skin_cancer.png",
        "info":
            "Includes melanoma and non-melanoma types (BCC, SCC). Caused mainly by UV exposure. Early detection via skin exams is critical.",
      },
      {
        "title": "Pancreatic Cancer",
        "desc": "CT images – Normal and Tumor.",
        "img": "assets/images/pancreatic_cancer.png",
        "info":
            "Pancreatic cancer starts in the pancreas. Symptoms are often late: weight loss, jaundice, and back pain. Detected using CT or endoscopic ultrasound.",
      },
      {
        "title": "Bladder Cancer",
        "desc": "MRI scans – NMIBC and MIBC.",
        "img": "assets/images/bladder_cancer.png",
        "info":
            "Begins in bladder lining. Blood in urine is the first sign. Diagnosed using cystoscopy and imaging scans.",
      },
      {
        "title": "Thyroid Cancer",
        "desc": "Ultrasound images – Benign and Malignant.",
        "img": "assets/images/thyroid_cancer.png",
        "info":
            "Develops in the thyroid gland. Symptoms include neck swelling or hoarseness. Diagnosed with ultrasound and fine needle biopsy.",
      },
      {
        "title": "Esophageal Cancer",
        "desc": "Endoscopic images – Benign and Malignant.",
        "img": "assets/images/esophagus_cancer.png",
        "info":
            "Affects the esophagus lining. Risk factors: smoking, alcohol, and acid reflux. Symptoms: swallowing difficulty, weight loss.",
      },
      {
        "title": "Ovarian Cancer",
        "desc": "Microscopic images – HGSC, CC, EC, LGSC, MC.",
        "img": "assets/images/ovarian_cancer.png",
        "info":
            "Ovarian cancer arises in the ovaries. Often silent in early stages. Detected through ultrasound and CA-125 blood tests.",
      },
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🧬 Cancer Types and Modalities"),
        content: SingleChildScrollView(
          child: Column(
            children: cancerInfo.map((cancer) {
              return cancerTypeItem(
                cancer["title"]!,
                cancer["desc"]!,
                cancer["img"]!,
                cancer["info"]!,
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  /// 🔍 Enhanced cancer type item with "More Info" button
  Widget cancerTypeItem(
    String title,
    String description,
    String imagePath,
    String moreInfo,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              imagePath,
              height: 60,
              width: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.image_not_supported,
                size: 60,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(description, style: const TextStyle(fontSize: 12)),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(title),
                        content: SingleChildScrollView(
                          child: Text(
                            moreInfo,
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("Close"),
                          ),
                        ],
                      ),
                    ),
                    child: const Text("More Info"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Cancer Classifier"),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: "Cancer Types",
            onPressed: showCancerTypesDialog,
          ),

          IconButton(
            icon: const Icon(Icons.history),
            tooltip: "History",
            onPressed: openHistoryPage,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: "Dashboard",
            onPressed: openDashboard,
          ),
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: "Toggle Theme",
            onPressed: widget.toggleTheme,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _image == null
                  ? const Text("No image selected")
                  : Image.file(_image!, height: 250),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: pickImageFromGallery,
                icon: const Icon(Icons.photo),
                label: const Text("Pick from Gallery (Single Image)"),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: pickMultipleImages,
                icon: const Icon(Icons.collections),
                label: const Text("Pick from Gallery (Multiple Images)"),
                style: ElevatedButton.styleFrom(),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: captureImageFromCamera,
                icon: const Icon(Icons.camera_alt),
                label: const Text("Capture with Camera"),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: showHowToUseDialog,
                icon: const Icon(Icons.help_outline),
                label: const Text("How to Use the App"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 214, 199, 255),
                ),
              ),
              const SizedBox(height: 20),
              if (_prediction != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      "Main Cancer Type:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(_prediction!),
                    if (_mainConfidence != null)
                      LinearProgressIndicator(
                        value: _mainConfidence! / 100,
                        color: Colors.blue,
                        backgroundColor: Colors.grey[300],
                      ),
                    const SizedBox(height: 10),
                    const Text(
                      "Subclass:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(_subclassPrediction ?? ""),
                    if (_subclassConfidence != null)
                      LinearProgressIndicator(
                        value: _subclassConfidence! / 100,
                        color: Colors.green,
                        backgroundColor: Colors.grey[300],
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ✅ HISTORY PAGE
class HistoryPage extends StatelessWidget {
  final List<Map<String, dynamic>> history;
  final Future<void> Function({bool single, Map<String, dynamic>? caseData})
  exportCSV;
  final Future<void> Function({bool single, Map<String, dynamic>? caseData})
  exportPDF;

  const HistoryPage({
    Key? key,
    required this.history,
    required this.exportCSV,
    required this.exportPDF,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Prediction History")),
      body: history.isEmpty
          ? const Center(child: Text("No history yet."))
          : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return Card(
                  child: ListTile(
                    leading: Image.file(
                      File(item["image"]),
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                    ),
                    title: Text(item["main"] ?? ""),
                    subtitle: Text(item["sub"] ?? ""),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'csv') {
                          await exportCSV(single: true, caseData: item);
                        } else {
                          await exportPDF(single: true, caseData: item);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'csv',
                          child: Text("Export as CSV"),
                        ),
                        const PopupMenuItem(
                          value: 'pdf',
                          child: Text("Export as PDF"),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          showModalBottomSheet(
            context: context,
            builder: (_) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.file_present),
                  title: const Text("Export All as CSV"),
                  onTap: () async {
                    Navigator.pop(context);
                    await exportCSV(single: false);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf),
                  title: const Text("Export All as PDF"),
                  onTap: () async {
                    Navigator.pop(context);
                    await exportPDF(single: false);
                  },
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.download),
        label: const Text("Export All"),
      ),
    );
  }
}

// ✅ CAMERA CAPTURE SCREEN (must be outside any other class)
class TakePictureScreen extends StatefulWidget {
  final CameraDescription camera;
  const TakePictureScreen({Key? key, required this.camera}) : super(key: key);

  @override
  _TakePictureScreenState createState() => _TakePictureScreenState();
}

class _TakePictureScreenState extends State<TakePictureScreen> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;

  @override
  void initState() {
    super.initState();
    _controller = CameraController(widget.camera, ResolutionPreset.medium);
    _initializeControllerFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Image')),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return CameraPreview(_controller);
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          try {
            await _initializeControllerFuture;
            final image = await _controller.takePicture();
            Navigator.pop(context, image);
          } catch (e) {
            print("Error taking picture: $e");
          }
        },
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}
