import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guests_list_view.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/widgets/page_header.dart';

class GuestsPanel extends StatelessWidget {
  const GuestsPanel({super.key, this.guestRepository});

  final GuestRepository? guestRepository;

  @override
  Widget build(BuildContext context) {
    final repository = guestRepository ?? GuestRepository();
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(title: 'Goście'),
          Expanded(child: GuestsListView(guestRepository: repository)),
        ],
      ),
    );
  }
}
