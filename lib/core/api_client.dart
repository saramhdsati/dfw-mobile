import 'api/api_base.dart';
import 'api/auth_account_api.dart';
import 'api/catalog_api.dart';
import 'api/orders_api.dart';
import 'api/vendor_api.dart';

export 'api/api_base.dart' show ApiException;

class DfwApiClient extends DfwApiBase
    with CatalogApiMixin, AuthAccountApiMixin, OrdersApiMixin, VendorApiMixin {
  DfwApiClient(super.state);
}
