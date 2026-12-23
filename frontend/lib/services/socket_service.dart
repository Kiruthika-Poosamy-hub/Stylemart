import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/api_config.dart';
import '../models/user_session.dart';
import '../screens/admin_orders_screen.dart';
import '../screens/admin_product_screen.dart';
import '../screens/admin_stock_screen.dart';
import '../screens/home_screen.dart';
import '../screens/orders_screen.dart';

class SocketService {
  static io.Socket? socket;
  static String? connectionToken;

  static void Function(Map<String, dynamic>)? onCatalogueUpdated;
  static void Function(Map<String, dynamic>)? onOrderUpdated;

  static void configureListeners() {
    onCatalogueUpdated = (Map<String, dynamic> data) {
      HomeScreen.refreshProducts();
      AdminStockScreen.refreshProducts();
      AdminProductScreenState.refreshProducts();
    };

    onOrderUpdated = (Map<String, dynamic> data) {
      OrdersScreenState.refreshOrders();
      AdminOrdersScreenState.refreshOrders();
    };
  }

  static Future<void> connect() async {
    String? token = await UserSession.getToken();

    if (token == null || token.trim().isEmpty) {
      return;
    }

    configureListeners();

    if (socket != null && connectionToken == token) {
      if (!socket!.connected) {
        socket!.connect();
      }

      return;
    }

    disconnect();

    Uri apiUri = Uri.parse(ApiConfig.baseUrl);
    String socketUrl = '${apiUri.scheme}://${apiUri.authority}';

    io.Socket newSocket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setPath('/api/socket.io/')
          .setTransports(<String>['websocket'])
          .setAuth(<String, dynamic>{'token': token})
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );

    socket = newSocket;
    connectionToken = token;

    newSocket.onConnect((dynamic data) {
      debugPrint('Socket.IO connected');
    });

    newSocket.onDisconnect((dynamic data) {
      debugPrint('Socket.IO disconnected');
    });

    newSocket.onConnectError((dynamic error) {
      debugPrint('Socket.IO connection error: $error');
    });

    newSocket.on('catalogue_updated', (dynamic data) {
      if (data is Map) {
        Map<String, dynamic> eventData = Map<String, dynamic>.from(data);

        if (onCatalogueUpdated != null) {
          onCatalogueUpdated!(eventData);
        }
      }
    });

    newSocket.on('order_updated', (dynamic data) {
      if (data is Map) {
        Map<String, dynamic> eventData = Map<String, dynamic>.from(data);

        if (onOrderUpdated != null) {
          onOrderUpdated!(eventData);
        }
      }
    });

    newSocket.connect();
  }

  static void disconnect() {
    if (socket != null) {
      socket!.disconnect();
      socket!.dispose();
    }

    socket = null;
    connectionToken = null;
  }
}
