import 'views/common/wallet_access/auth_setup_flow_test.dart'
    as auth_setup_flow_test;
import 'services/wallet_access/passkey/passkey_envelope_test.dart'
    as passkey_envelope_test;
import 'services/wallet_access/passkey/passkey_credential_backend_test.dart'
    as passkey_credential_backend_test;
import 'views/common/wallet_access/wallet_protection_native_passkey_test.dart'
    as wallet_protection_native_passkey_test;
import 'services/wallet_access/passkey/security_key/linux_security_key_authenticator_test.dart'
    as linux_security_key_authenticator_test;
import 'services/wallet_access/passkey/security_key/security_key_bridge_test.dart'
    as security_key_bridge_test;
import 'views/common/wallet_access/security_key_prompt_host_test.dart'
    as security_key_prompt_host_test;
import 'services/wallet_transfer/wallet_transfer_config_test.dart'
    as wallet_transfer_config_test;
import 'views/wallet_transfer_strings_test.dart'
    as wallet_transfer_strings_test;
import 'views/wallet_move/read_wallet_transfer_secret_test.dart'
    as read_wallet_transfer_secret_test;
import 'views/wallet_move/wallet_move_receive_test.dart'
    as wallet_move_receive_test;
import 'views/wallet_move/wallet_move_send_test.dart' as wallet_move_send_test;
import 'views/wallet_move/wallet_transfer_entry_points_test.dart'
    as wallet_transfer_entry_points_test;
import 'views/wallet_backup/passkey_backup_section_test.dart'
    as passkey_backup_section_test;
import 'views/wallet_backup/passkey_backup_setup_test.dart'
    as passkey_backup_setup_test;
import 'views/wallet_backup/passkey_backup_restore_test.dart'
    as passkey_backup_restore_test;
import 'services/wallet_transfer/wallet_transfer_secret_test.dart'
    as wallet_transfer_secret_test;
import 'services/wallet_move/wallet_move_protocol_test.dart'
    as wallet_move_protocol_test;
import 'services/wallet_move/wallet_move_vector_test.dart'
    as wallet_move_vector_test;
import 'services/wallet_access/passkey/passkey_registration_test.dart'
    as passkey_registration_test;
import 'services/wallet_backup/passkey_backup_record_test.dart'
    as passkey_backup_record_test;
import 'services/wallet_backup/passkey_backup_service_test.dart'
    as passkey_backup_service_test;
import 'services/wallet_backup/stores/backup_stores_test.dart'
    as backup_stores_test;
import 'bloc/wallet_protection_bloc_test.dart' as wallet_protection_bloc_test;
import 'services/wallet_access/swap_submission_lock_test.dart'
    as swap_submission_lock_test;
import 'services/wallet_access/wallet_credential_cleanup_test.dart'
    as wallet_credential_cleanup_test;
import 'services/wallet_access/wallet_access_service_test.dart'
    as wallet_access_service_test;
import 'services/wallet_access/wallet_access_rollback_test.dart'
    as wallet_access_rollback_test;
import 'services/wallet_access/artifact_privacy_test.dart'
    as artifact_privacy_test;
import 'bloc/update_bloc_dismissal_test.dart' as update_bloc_dismissal_test;
import 'bloc/version_info_bloc_test.dart' as version_info_bloc_test;
import 'sdk/window_close_handler_test.dart' as window_close_handler_test;
import 'services/wallet_access/native_credential_backend_channel_test.dart'
    as native_credential_backend_channel_test;
import 'services/wallet_access/native_credential_backend_linux_test.dart'
    as native_credential_backend_linux_test;
import 'services/wallet_access/password_rotation_envelope_test.dart'
    as password_rotation_envelope_test;
import 'tests/wallet/recovery_evidence_test.dart';
import 'views/common/wallet_access/managed_wallet_access_test.dart'
    as managed_wallet_access_test;
import 'views/common/wallet_access/auth_accessibility_test.dart'
    as auth_accessibility_test;
import 'views/common/wallet_access/auth_recovery_accessibility_test.dart'
    as auth_recovery_accessibility_test;
import 'views/common/wallet_access/auth_settings_accessibility_test.dart'
    as auth_settings_accessibility_test;
import 'services/wallet_access/web_credential_bridge_test.dart'
    as web_credential_bridge_test;
import 'services/wallet_access/financial_operation_gate_test.dart'
    as financial_operation_gate_test;
import 'services/wallet_access/app_lock_boundary_test.dart'
    as app_lock_boundary_test;
import 'services/wallet_access/wallet_operation_gate_test.dart'
    as wallet_operation_gate_test;
import 'services/wallet_access/unlock_coordinator_test.dart'
    as unlock_coordinator_test;
import 'views/settings/wallet_display_name_section_test.dart'
    as wallet_display_name_section_test;
import 'views/settings/passkey_replacement_section_test.dart'
    as passkey_replacement_section_tests;
import 'views/settings/password_update_provider_test.dart'
    as password_update_provider_tests;
import 'views/settings/wallet_removal_section_test.dart'
    as wallet_removal_section_tests;
import 'views/settings/settings_menu_layout_test.dart'
    as settings_menu_layout_test;
import 'tests/integration_test_runner_test.dart'
    as integration_test_runner_test;
import 'tests/mm2/prefetch_native_kdf_test.dart' as prefetch_native_kdf_test;
import 'tests/swap/solana_trade_dispatch_test.dart'
    as solana_trade_dispatch_test;
import 'tests/mm2/mm2_initialization_test.dart' as mm2_initialization_test;
import 'tests/mm2/kdf_data_directory_test.dart' as kdf_data_directory_test;
import 'tests/mm2/solana_build_config_test.dart' as solana_build_config_test;
import 'tests/swap/solana_trading_test.dart' as solana_trading_test;
import 'tests/swap/solana_atomic_lifecycle_test.dart'
    as solana_atomic_lifecycle_test;

import 'package:flutter_test/flutter_test.dart';

import 'views/wallets_manager/widgets/wallet_list_item_test.dart'
    as wallet_list_item_test;
import 'views/settings/security_recovery_flow_test.dart'
    as security_recovery_flow_test;
import 'views/settings/recovery_plates_test.dart' as recovery_plates_test;
import 'views/common/wallet_access/wallet_protection_states_test.dart'
    as wallet_protection_states_test;
import 'views/common/wallet_access/wallet_lock_screen_test.dart'
    as wallet_lock_screen_test;
import 'views/common/wallet_access/wallet_authorization_form_test.dart'
    as wallet_authorization_form_test;
import 'views/common/wallet_access/password_autofill_test.dart'
    as password_autofill_test;
import 'views/common/wallet_password_dialog/wallet_password_dialog_test.dart'
    as wallet_password_dialog_test;

import 'services/file_loader/diagnostic_artifacts_test.dart'
    as diagnostic_artifacts_test;
import 'services/file_loader/document_picker_only_test.dart'
    as document_picker_only_test;
import 'services/file_loader/guarded_file_saver_test.dart'
    as guarded_file_saver_test;
import 'services/file_loader/legacy_export_residue_test.dart'
    as legacy_export_residue_test;
import 'services/logger/safe_log_exporter_test.dart' as safe_log_exporter_test;
import 'services/logger/logger_privacy_test.dart' as logger_privacy_test;
import 'services/feedback/app_feedback_wrapper_test.dart'
    as app_feedback_wrapper_test;
import 'services/feedback/feedback_diagnostics_test.dart'
    as feedback_diagnostics_test;
import 'services/feedback/feedback_screenshot_privacy_test.dart'
    as feedback_screenshot_privacy_test;
import 'bloc/security_settings/private_key_export_bloc_test.dart'
    as private_key_export_bloc_test;
import 'services/security/private_key_export_delivery_test.dart'
    as private_key_export_delivery_test;
import 'services/security/private_key_export_service_test.dart'
    as private_key_export_service_test;
import 'views/settings/private_key_export_password_dialog_test.dart'
    as private_key_export_password_dialog_test;
import 'views/settings/private_key_export_flow_test.dart'
    as private_key_export_flow_test;
import 'views/settings/seed_private_key_export_guard_test.dart'
    as seed_private_key_export_guard_test;
import 'support/contrast_test.dart' as contrast_test;
import 'theme/theme_color_roles_test.dart' as theme_color_roles_test;
import 'shared/widgets/auto_scroll_text_test.dart' as auto_scroll_text_test;
import 'shared/widgets/scale_down_or_scroll_test.dart'
    as scale_down_or_scroll_test;
import 'shared/screenshot/capture_protected_test.dart'
    as capture_protected_test;
import 'services/device/windows_device_controls_test.dart'
    as windows_device_controls_test;
import 'services/clipboard/secret_clipboard_platform_test.dart'
    as secret_clipboard_platform_test;
import 'services/clipboard/secret_clipboard_test.dart' as secret_clipboard_test;
import 'shared/widgets/notice_banner_test.dart' as notice_banner_test;
import 'shared/widgets/reduced_motion_scope_test.dart'
    as reduced_motion_scope_test;
import 'bloc/legal_agreement/legal_agreement_bloc_test.dart'
    as legal_agreement_bloc_test;
import 'views/wallets_manager/widgets/inline_legal_acceptance_test.dart'
    as inline_legal_acceptance_test;

import 'services/initializer/app_error_handling_test.dart'
    as app_error_handling_test;
import 'services/initializer/startup_failure_test.dart' as startup_failure_test;
import 'views/startup_failure/startup_failure_page_test.dart'
    as startup_failure_page_test;
import 'services/storage/app_storage_test.dart' as app_storage_test;
import 'tests/fiat/fiat_provider_availability_test.dart'
    as fiat_provider_availability_test;
import 'views/settings/widgets/security_settings/legacy_migration_cleanup_plate_test.dart'
    as legacy_migration_cleanup_plate_test;
import 'views/wallets_manager/widgets/legacy_migration_compatibility_dialog_test.dart'
    as legacy_migration_compatibility_dialog_test;
import 'views/wallets_manager/widgets/wallet_simple_import_test.dart'
    as wallet_simple_import_test;
import 'views/wallets_manager/widgets/seed_restore_passkey_prompt_test.dart'
    as seed_restore_passkey_prompt_test;

// Suites that only expose `main()`, imported with a prefix so they can be
// aggregated here. CI runs *only* this file
// (.github/workflows/unit-tests-on-pr.yml), so a test file that is not
// reachable from here never runs - these 18 were silently skipped.
import 'bloc/cex_market_data/common/update_frequency_backoff_strategy_test.dart'
    as update_frequency_backoff_strategy_test;
import 'bloc/cex_market_data/profit_loss/profit_loss_calculator_test.dart'
    as profit_loss_calculator_test;
import 'bloc/cex_market_data/profit_loss/profit_loss_repository_test.dart'
    as profit_loss_repository_test;
import 'bloc/assets_overview/asset_overview_bloc_test.dart'
    as asset_overview_bloc_test;
import 'bloc/cex_market_data/portfolio_growth/portfolio_growth_repository_test.dart'
    as portfolio_growth_repository_test;
import 'views/wallet/portfolio_profit_loss_views_test.dart'
    as portfolio_profit_loss_views_test;
import 'services/initializer/legacy_app_settings_migration_service_test.dart'
    as legacy_app_settings_migration_service_test;
import 'shared/utils/formatters_test.dart' as formatters_test;
import 'shared/widgets/connect_wallet_button_test.dart'
    as connect_wallet_button_test;
import 'shared/widgets/remember_wallet_service_test.dart'
    as remember_wallet_service_test;
import 'shared/widgets/app_dialog_test.dart' as app_dialog_test;
import 'shared/widgets/terms_consent_text_test.dart' as terms_consent_text_test;
import 'tests/analytics/firebase_config_test.dart' as firebase_config_test;
import 'tests/analytics/firebase_analytics_api_test.dart'
    as firebase_analytics_api_test;
import 'tests/analytics_test.dart' as analytics_test;
import 'tests/custom_token_import/custom_token_import_bloc_test.dart'
    as custom_token_import_bloc_test;
import 'tests/custom_token_import/custom_token_import_repository_test.dart'
    as custom_token_import_repository_test;
import 'tests/fiat/fiat_default_preference_test.dart'
    as fiat_default_preference_test;
import 'tests/fiat/tron_fiat_mapping_test.dart' as tron_fiat_mapping_test;
import 'tests/fiat/fiat_provider_failure_test.dart'
    as fiat_provider_failure_test;
import 'tests/fiat/fiat_provider_credentials_test.dart'
    as fiat_provider_credentials_test;
import 'tests/mm2/lifi_proxy_url_test.dart' as lifi_proxy_url_test;
import 'tests/mm2/prefetch_native_kdf_test.dart' as prefetch_native_kdf_test;
import 'tests/mm2/sdk_build_manifest_test.dart' as sdk_build_manifest_test;
import 'tests/ci/lifi_workflow_contract_test.dart'
    as lifi_workflow_contract_test;
import 'tests/mm2/tron_gasless_provider_config_test.dart'
    as tron_gasless_provider_config_test;
import 'tests/wallet/activated_coin_id_migration_test.dart'
    as activated_coin_id_migration_test;
import 'tests/nfts/nft_main_bloc_test.dart' as nft_main_bloc_test;
import 'tests/nfts/nft_main_repo_test.dart' as nft_main_repo_test;
import 'tests/nfts/nft_supported_chains_test.dart' as nft_supported_chains_test;
import 'tests/nfts/nft_tabs_widget_test.dart' as nft_tabs_widget_test;
import 'tests/views/dex/simple/form/tables/coins_table_item_key_test.dart'
    as coins_table_item_key_test;
import 'tests/views/dex/simple/form/tables/table_utils_test.dart'
    as table_utils_test;
import 'tests/views/dex/swap_terminal_status_test.dart'
    as swap_terminal_status_test;
import 'tests/wallet/coin_details/gasless_pending_transfer_panel_test.dart'
    as gasless_pending_transfer_panel_test;
import 'tests/wallet/coin_details/gasless_recovery_banner_scope_test.dart'
    as gasless_recovery_banner_scope_test;
import 'tests/wallet/coin_details/gasless_support_diagnostics_test.dart'
    as gasless_support_diagnostics_test;
import 'views/common/hw_wallet_dialog/trezor_dialog_select_wallet_test.dart'
    as trezor_dialog_select_wallet_test;
import 'views/wallets_manager/widgets/hardware_wallets_manager_test.dart'
    as hardware_wallets_manager_test;
import 'views/wallets_manager/widgets/wallet_login_test.dart'
    as wallet_login_test;
import 'views/wallets_manager/widgets/wallet_login_unlock_lost_test.dart'
    as wallet_login_unlock_lost_test;
import 'views/wallets_manager/widgets/wallets_manager_entry_test.dart'
    as wallets_manager_entry_test;
import 'views/wallets_manager/widgets/wallet_opened_elsewhere_test.dart'
    as wallet_opened_elsewhere_test;
import 'views/wallets_manager/widgets/wallets_manager_test.dart'
    as wallets_manager_test;

import 'tests/dex/order_model_validation_test.dart';
import 'tests/dex/trading_entities_guards_test.dart';
import 'tests/dex/history_list_test.dart' as history_list_test;
import 'tests/encryption/encrypt_data_tests.dart';
import 'tests/wallet_file/wallet_file_codec_test.dart';
import 'tests/wallet_file/wallet_file_format_test.dart';
import 'tests/wallet_file/wallet_file_vectors_test.dart';
import 'views/wallets_manager/widgets/wallet_import_by_file_test.dart'
    as wallet_import_by_file_test;
import 'tests/fiat/fiat_checkout_url_allowlist_test.dart'
    as fiat_checkout_url_allowlist_test;
import 'tests/formatter/compare_dex_to_cex_tests.dart';
import 'tests/formatter/cut_trailing_zeros_tests.dart';
import 'tests/formatter/duration_format_tests.dart';
import 'tests/formatter/format_amount_tests.dart';
import 'tests/formatter/format_amount_test_alt_tests.dart';
import 'tests/formatter/format_dex_amt_tests.dart';
import 'tests/formatter/fiat_format_tests.dart';
import 'tests/formatter/formatted_date_tests.dart';
import 'tests/formatter/leading_zeros_tests.dart';
import 'tests/formatter/number_without_exponent_tests.dart';
import 'tests/formatter/text_input_formatter_tests.dart';
import 'tests/formatter/truncate_hash_tests.dart';
import 'tests/helpers/calculate_buy_amount_tests.dart';
import 'tests/helpers/get_sell_amount_tests.dart';
import 'tests/helpers/max_min_rational_tests.dart';
import 'tests/helpers/total_24_change_tests.dart';
import 'tests/helpers/total_fee_test.dart';
import 'tests/helpers/update_sell_amount_tests.dart';
import 'tests/helpers/update_version_compare_tests.dart';
import 'tests/gasless/tron_gasless_policy_test.dart';
import 'tests/password/validate_password_tests.dart';
import 'tests/password/validate_rpc_password_tests.dart';
import 'tests/sorting/sorting_tests.dart';
import 'tests/router/swap_route_alias_test.dart' as swap_route_alias_test;
import 'tests/swap/swap_accessibility_test.dart' as swap_accessibility_test;
import 'tests/swap/swap_asset_picker_test.dart' as swap_asset_picker_test;
import 'tests/swap/swap_catalog_test.dart' as swap_catalog_test;
import 'tests/swap/swap_copy_test.dart' as swap_copy_test;
import 'tests/swap/swap_failure_copy_test.dart' as swap_failure_copy_test;
import 'tests/swap/swap_failure_copy_offers_test.dart'
    as swap_failure_copy_offers_test;
import 'tests/swap/swap_execution_bloc_test.dart' as swap_execution_bloc_test;
import 'tests/swap/swap_execution_registry_test.dart'
    as swap_execution_registry_test;
import 'tests/swap/swap_quote_budget_test.dart' as swap_quote_budget_test;
import 'tests/swap/swap_history_repository_test.dart'
    as swap_history_repository_test;
import 'tests/swap/swap_indicative_quote_test.dart'
    as swap_indicative_quote_test;
import 'tests/swap/swap_signed_out_cta_test.dart' as swap_signed_out_cta_test;
import 'tests/swap/swap_signed_out_entry_test.dart'
    as swap_signed_out_entry_test;
import 'tests/swap/swap_signed_out_pricing_test.dart'
    as swap_signed_out_pricing_test;
import 'tests/swap/swap_signed_out_repository_test.dart'
    as swap_signed_out_repository_test;
import 'tests/swap/swap_shell_test.dart' as swap_shell_test;
import 'tests/swap/swap_fee_vs_impact_test.dart' as swap_fee_vs_impact_test;
import 'tests/swap/swap_legal_gate_test.dart' as swap_legal_gate_test;
import 'tests/swap/swap_provider_notice_test.dart' as swap_provider_notice_test;
import 'tests/swap/swap_shell_backup_notice_button_test.dart'
    as swap_shell_backup_notice_button_test;
import 'tests/swap/swap_shell_backup_notice_test.dart'
    as swap_shell_backup_notice_test;
import 'tests/swap/swap_shell_breakpoint_test.dart'
    as swap_shell_breakpoint_test;
import 'tests/swap/swap_slippage_test.dart' as swap_slippage_test;
import 'tests/swap/swap_sources_test.dart' as swap_sources_test;
import 'tests/swap/swap_atomic_exact_price_test.dart'
    as swap_atomic_exact_price_test;
import 'tests/swap/swap_widgets_test.dart' as swap_widgets_test;
import 'tests/swap/swap_surface_ui_waiting_test.dart'
    as swap_surface_ui_waiting_test;
import 'tests/swap/swap_ux_capture_test.dart' as swap_ux_capture_test;
import 'tests/swap/wallet_swap_status_test.dart' as wallet_swap_status_test;
import 'tests/swap/swap_bloc_preparation_test.dart'
    as swap_bloc_preparation_test;
import 'tests/swap/swap_bloc_stream_test.dart' as swap_bloc_stream_test;
import 'tests/swap/swap_preferences_mode_test.dart'
    as swap_preferences_mode_test;
import 'tests/swap/swap_quote_stream_test.dart' as swap_quote_stream_test;
import 'tests/swap/unified_swap_bloc_test.dart' as unified_swap_bloc_test;
import 'tests/swap/unified_swap_catalog_bloc_test.dart'
    as unified_swap_catalog_bloc_test;
import 'tests/swap/unified_swap_repository_test.dart'
    as unified_swap_repository_test;
import 'tests/swap/swap_src_analytics_test.dart' as swap_src_analytics_test;
import 'tests/swap/swap_src_atomic_limits_test.dart'
    as swap_src_atomic_limits_test;
import 'tests/swap/swap_src_atomic_quote_test.dart'
    as swap_src_atomic_quote_test;
import 'tests/swap/swap_src_models_test.dart' as swap_src_models_test;
import 'tests/swap/swap_src_atomic_offers_test.dart'
    as swap_src_atomic_offers_test;
import 'tests/swap/swap_src_atomic_max_claim_test.dart'
    as swap_src_atomic_max_claim_test;
import 'tests/swap/swap_src_atomic_refund_test.dart'
    as swap_src_atomic_refund_test;
import 'tests/swap/swap_bloc_max_activation_test.dart'
    as swap_bloc_max_activation_test;
import 'tests/swap/swap_order_book_offers_test.dart'
    as swap_order_book_offers_test;
import 'tests/swap/unified_swap_repository_offers_test.dart'
    as unified_swap_repository_offers_test;
import 'tests/swap/swap_src_repository_test.dart' as swap_src_repository_test;
import 'tests/swap/swap_native_max_reserve_test.dart'
    as swap_native_max_reserve_test;
import 'tests/swap/swap_src_routed_max_test.dart' as swap_src_routed_max_test;
import 'tests/swap/swap_routed_max_fees_test.dart' as swap_routed_max_fees_test;
import 'tests/swap/lifi_integrator_policy_test.dart'
    as lifi_integrator_policy_test;
import 'tests/swap/swap_routed_funding_test.dart' as swap_routed_funding_test;
import 'tests/swap/swap_release_integration_test.dart'
    as swap_release_integration_test;
import 'tests/swap/swap_routed_payout_test.dart' as swap_routed_payout_test;
import 'tests/swap/swap_src_routed_offer_test.dart'
    as swap_src_routed_offer_test;
import 'tests/swap/swap_src_routed_quote_log_test.dart'
    as swap_src_routed_quote_log_test;
import 'tests/swap/swap_src_routed_quote_test.dart'
    as swap_src_routed_quote_test;
import 'tests/swap/swap_src_services_assets_test.dart'
    as swap_src_services_assets_test;
import 'tests/swap/swap_src_services_analytics_test.dart'
    as swap_src_services_analytics_test;
import 'tests/swap/swap_src_services_session_test.dart'
    as swap_src_services_session_test;
import 'tests/swap/swap_src_storage_test.dart' as swap_src_storage_test;
import 'tests/swap/swap_exec_atomic_delay_test.dart'
    as swap_exec_atomic_delay_test;
import 'tests/swap/swap_exec_atomic_engine_test.dart'
    as swap_exec_atomic_engine_test;
import 'tests/swap/swap_exec_atomic_executor_test.dart'
    as swap_exec_atomic_executor_test;
import 'tests/swap/swap_exec_atomic_snapshot_test.dart'
    as swap_exec_atomic_snapshot_test;
import 'tests/swap/swap_exec_atomic_timeouts_test.dart'
    as swap_exec_atomic_timeouts_test;
import 'tests/swap/swap_exec_atomic_tracking_test.dart'
    as swap_exec_atomic_tracking_test;
import 'tests/swap/swap_exec_fix_maker_test.dart' as swap_exec_fix_maker_test;
import 'tests/swap/swap_exec_fix_orders_test.dart' as swap_exec_fix_orders_test;
import 'tests/swap/swap_exec_fix_registry_test.dart'
    as swap_exec_fix_registry_test;
import 'tests/swap/swap_exec_fix_services_test.dart'
    as swap_exec_fix_services_test;
import 'tests/swap/swap_exec_fix_start_test.dart' as swap_exec_fix_start_test;
import 'tests/swap/swap_exec_fix_tracking_test.dart'
    as swap_exec_fix_tracking_test;
import 'tests/swap/swap_exec_handle_test.dart' as swap_exec_handle_test;
import 'tests/swap/swap_exec_history_test.dart' as swap_exec_history_test;
import 'tests/swap/swap_exec_registry_test.dart' as swap_exec_registry_test;
import 'tests/swap/swap_exec_registry_unanswered_test.dart'
    as swap_exec_registry_unanswered_test;
import 'tests/swap/swap_exec_routed_executor_test.dart'
    as swap_exec_routed_executor_test;
import 'tests/swap/swap_exec_routed_failure_test.dart'
    as swap_exec_routed_failure_test;
import 'tests/swap/swap_exec_routed_snapshot_test.dart'
    as swap_exec_routed_snapshot_test;
import 'tests/swap/swap_exec_values_test.dart' as swap_exec_values_test;
import 'tests/swap/swap_bloc_activity_test.dart' as swap_bloc_activity_test;
import 'tests/swap/swap_bloc_alternatives_test.dart'
    as swap_bloc_alternatives_test;
import 'tests/swap/swap_bloc_evaluation_test.dart' as swap_bloc_evaluation_test;
import 'tests/swap/swap_bloc_execution_test.dart' as swap_bloc_execution_test;
import 'tests/swap/swap_bloc_execution_live_test.dart'
    as swap_bloc_execution_live_test;
import 'tests/swap/swap_motion_effects_test.dart' as swap_motion_effects_test;
import 'tests/swap/swap_motion_ambient_test.dart' as swap_motion_ambient_test;
import 'tests/swap/swap_timeline_motion_test.dart' as swap_timeline_motion_test;
import 'tests/swap/swap_step_pulse_test.dart' as swap_step_pulse_test;
import 'tests/swap/swap_timeline_links_test.dart' as swap_timeline_links_test;
import 'tests/swap/swap_screen_focus_test.dart' as swap_screen_focus_test;
import 'tests/swap/swap_keep_open_copy_test.dart' as swap_keep_open_copy_test;
import 'tests/swap/swap_exec_checks_test.dart' as swap_exec_checks_test;
import 'tests/swap/swap_surface_ui_checked_test.dart'
    as swap_surface_ui_checked_test;
import 'tests/swap/swap_tab_signals_test.dart' as swap_tab_signals_test;
import 'tests/swap/swap_refund_tone_test.dart' as swap_refund_tone_test;
import 'tests/swap/swap_status_hero_motion_test.dart'
    as swap_status_hero_motion_test;
import 'tests/swap/swap_surface_ui_moments_test.dart'
    as swap_surface_ui_moments_test;
import 'tests/swap/swap_exec_times_test.dart' as swap_exec_times_test;
import 'tests/swap/swap_surface_ui_time_test.dart' as swap_surface_ui_time_test;
import 'tests/swap/swap_surface_ui_handoff_test.dart'
    as swap_surface_ui_handoff_test;
import 'tests/swap/swap_common_ui_button_motion_test.dart'
    as swap_common_ui_button_motion_test;
import 'tests/swap/swap_bloc_fix_doubt_test.dart' as swap_bloc_fix_doubt_test;
import 'tests/swap/swap_bloc_fix_review_test.dart' as swap_bloc_fix_review_test;
import 'tests/swap/swap_bloc_fix_timers_test.dart' as swap_bloc_fix_timers_test;
import 'tests/swap/swap_bloc_intent_test.dart' as swap_bloc_intent_test;
import 'tests/swap/swap_bloc_max_silent_test.dart' as swap_bloc_max_silent_test;
import 'tests/swap/swap_bloc_offers_test.dart' as swap_bloc_offers_test;
import 'tests/swap/swap_bloc_opening_test.dart' as swap_bloc_opening_test;
import 'tests/swap/swap_bloc_review_test.dart' as swap_bloc_review_test;
import 'tests/swap/swap_bloc_start_test.dart' as swap_bloc_start_test;
import 'tests/swap/swap_bloc_start_path_test.dart' as swap_bloc_start_path_test;
import 'tests/swap/swap_bloc_start_refund_test.dart'
    as swap_bloc_start_refund_test;
import 'tests/swap/swap_bloc_session_followups_test.dart'
    as swap_bloc_session_followups_test;
import 'tests/swap/swap_bloc_start_session_test.dart'
    as swap_bloc_start_session_test;
import 'tests/swap/swap_submission_authorization_test.dart'
    as swap_submission_authorization_test;
import 'tests/swap/swap_bloc_timers_test.dart' as swap_bloc_timers_test;
import 'tests/swap/swap_bloc_validation_test.dart' as swap_bloc_validation_test;
import 'tests/swap/swap_bloc_values_test.dart' as swap_bloc_values_test;
import 'tests/swap/swap_entry_ui_address_gate_test.dart'
    as swap_entry_ui_address_gate_test;
import 'tests/swap/swap_entry_ui_cards_test.dart' as swap_entry_ui_cards_test;
import 'tests/swap/swap_entry_ui_cta_side_test.dart'
    as swap_entry_ui_cta_side_test;
import 'tests/swap/swap_entry_ui_cta_test.dart' as swap_entry_ui_cta_test;
import 'tests/swap/swap_entry_delight_test.dart' as swap_entry_delight_test;
import 'tests/swap/swap_entry_ui_stability_test.dart'
    as swap_entry_ui_stability_test;
import 'tests/swap/swap_review_changes_test.dart' as swap_review_changes_test;
import 'tests/swap/swap_review_commit_test.dart' as swap_review_commit_test;
import 'tests/swap/swap_entry_ui_decimals_test.dart'
    as swap_entry_ui_decimals_test;
import 'tests/swap/swap_entry_ui_failures_test.dart'
    as swap_entry_ui_failures_test;
import 'tests/swap/swap_entry_ui_fee_shortfall_test.dart'
    as swap_entry_ui_fee_shortfall_test;
import 'tests/swap/swap_entry_ui_form_test.dart' as swap_entry_ui_form_test;
import 'tests/swap/swap_entry_ui_max_announce_test.dart'
    as swap_entry_ui_max_announce_test;
import 'tests/swap/swap_entry_ui_messages_test.dart'
    as swap_entry_ui_messages_test;
import 'tests/swap/swap_entry_ui_offers_test.dart' as swap_entry_ui_offers_test;
import 'tests/swap/swap_entry_ui_options_test.dart'
    as swap_entry_ui_options_test;
import 'tests/swap/swap_entry_ui_panel_start_test.dart'
    as swap_entry_ui_panel_start_test;
import 'tests/swap/swap_entry_ui_picker_flow_test.dart'
    as swap_entry_ui_picker_flow_test;
import 'tests/swap/swap_entry_ui_picker_layout_test.dart'
    as swap_entry_ui_picker_layout_test;
import 'tests/swap/swap_entry_ui_picker_test.dart' as swap_entry_ui_picker_test;
import 'tests/swap/swap_entry_ui_rate_limit_test.dart'
    as swap_entry_ui_rate_limit_test;
import 'tests/swap/swap_entry_ui_review_details_test.dart'
    as swap_entry_ui_review_details_test;
import 'tests/swap/swap_entry_ui_review_costs_test.dart'
    as swap_entry_ui_review_costs_test;
import 'tests/swap/swap_entry_ui_review_test.dart' as swap_entry_ui_review_test;
import 'tests/swap/swap_entry_ui_slippage_test.dart'
    as swap_entry_ui_slippage_test;
import 'tests/swap/swap_entry_ui_strip_test.dart' as swap_entry_ui_strip_test;
import 'tests/swap/swap_entry_ui_wallet_test.dart' as swap_entry_ui_wallet_test;
import 'tests/swap/swap_mobile_layout_test.dart' as swap_mobile_layout_test;
import 'tests/swap/swap_surface_ui_actions_test.dart'
    as swap_surface_ui_actions_test;
import 'tests/swap/swap_surface_ui_activity_more_test.dart'
    as swap_surface_ui_activity_more_test;
import 'tests/swap/swap_surface_ui_activity_test.dart'
    as swap_surface_ui_activity_test;
import 'tests/swap/swap_surface_ui_cancel_test.dart'
    as swap_surface_ui_cancel_test;
import 'tests/swap/swap_surface_ui_evidence_test.dart'
    as swap_surface_ui_evidence_test;
import 'tests/swap/swap_surface_ui_failures_test.dart'
    as swap_surface_ui_failures_test;
import 'tests/swap/swap_surface_ui_link_errors_test.dart'
    as swap_surface_ui_link_errors_test;
import 'tests/swap/swap_surface_ui_link_schemes_test.dart'
    as swap_surface_ui_link_schemes_test;
import 'tests/swap/swap_open_advanced_test.dart' as swap_open_advanced_test;
import 'tests/swap/swap_surface_ui_links_test.dart'
    as swap_surface_ui_links_test;
import 'tests/swap/swap_surface_ui_notices_test.dart'
    as swap_surface_ui_notices_test;
import 'tests/swap/swap_surface_ui_outcomes_test.dart'
    as swap_surface_ui_outcomes_test;
import 'tests/swap/swap_surface_ui_page_test.dart' as swap_surface_ui_page_test;
import 'tests/swap/swap_surface_ui_progress_test.dart'
    as swap_surface_ui_progress_test;
import 'tests/swap/swap_surface_ui_running_test.dart'
    as swap_surface_ui_running_test;
import 'tests/swap/swap_surface_ui_scope_test.dart'
    as swap_surface_ui_scope_test;
import 'tests/swap/swap_surface_ui_seen_test.dart' as swap_surface_ui_seen_test;
import 'tests/swap/swap_surface_ui_shell_test.dart'
    as swap_surface_ui_shell_test;
import 'tests/swap/swap_common_ui_actions_test.dart'
    as swap_common_ui_actions_test;
import 'tests/swap/swap_common_ui_buttons_test.dart'
    as swap_common_ui_buttons_test;
import 'tests/swap/swap_common_ui_card_pair_test.dart'
    as swap_common_ui_card_pair_test;
import 'tests/swap/swap_common_ui_content_test.dart'
    as swap_common_ui_content_test;
import 'tests/swap/swap_common_ui_details_test.dart'
    as swap_common_ui_details_test;
import 'tests/swap/swap_common_ui_failure_copy_test.dart'
    as swap_common_ui_failure_copy_test;
import 'tests/swap/swap_common_ui_fix_copy_test.dart'
    as swap_common_ui_fix_copy_test;
import 'tests/swap/swap_common_ui_fix_widgets_test.dart'
    as swap_common_ui_fix_widgets_test;
import 'tests/swap/swap_common_ui_format_test.dart'
    as swap_common_ui_format_test;
import 'tests/swap/swap_common_ui_hero_test.dart' as swap_common_ui_hero_test;
import 'tests/swap/swap_common_ui_issue_copy_test.dart'
    as swap_common_ui_issue_copy_test;
import 'tests/swap/swap_common_ui_layout_test.dart'
    as swap_common_ui_layout_test;
import 'tests/swap/swap_common_ui_outcome_test.dart'
    as swap_common_ui_outcome_test;
import 'tests/swap/swap_common_ui_palette_test.dart'
    as swap_common_ui_palette_test;
import 'tests/swap/swap_common_ui_recovery_test.dart'
    as swap_common_ui_recovery_test;
import 'tests/swap/swap_common_ui_sheet_scaffold_test.dart'
    as swap_common_ui_sheet_scaffold_test;
import 'tests/swap/swap_common_ui_sheet_test.dart' as swap_common_ui_sheet_test;
import 'tests/swap/swap_common_ui_status_test.dart'
    as swap_common_ui_status_test;
import 'tests/swap/swap_common_ui_timeline_test.dart'
    as swap_common_ui_timeline_test;
import 'tests/swap/swap_wiring_app_root_test.dart' as swap_wiring_app_root_test;
import 'tests/swap/swap_wiring_coin_page_test.dart'
    as swap_wiring_coin_page_test;
import 'tests/swap/swap_wiring_desktop_menu_test.dart'
    as swap_wiring_desktop_menu_test;
import 'tests/swap/swap_wiring_layout_test.dart' as swap_wiring_layout_test;
import 'tests/swap/swap_wiring_mobile_menu_test.dart'
    as swap_wiring_mobile_menu_test;
import 'tests/swap/swap_wiring_routed_entry_test.dart'
    as swap_wiring_routed_entry_test;
import 'tests/swap/swap_wiring_router_test.dart' as swap_wiring_router_test;
import 'tests/swap/swap_wiring_swap_data_test.dart'
    as swap_wiring_swap_data_test;
import 'tests/swap/swap_catalog_arrivals_test.dart'
    as swap_catalog_arrivals_test;
import 'tests/swap/swap_catalog_signed_out_test.dart'
    as swap_catalog_signed_out_test;
import 'tests/swap/swap_sign_in_form_test.dart' as swap_sign_in_form_test;
import 'tests/swap/swap_sign_in_layout_test.dart' as swap_sign_in_layout_test;
import 'tests/swap/swap_sign_in_services_test.dart'
    as swap_sign_in_services_test;
import 'tests/swap/swap_sign_in_surface_test.dart' as swap_sign_in_surface_test;
import 'tests/swaps/my_recent_swaps_response_tests.dart';
import 'tests/system_health/http_head_time_provider_tests.dart';
import 'tests/system_health/http_time_provider_tests.dart';
import 'tests/system_health/ntp_time_provider_tests.dart';
import 'tests/system_health/system_clock_repository_tests.dart';
import 'tests/system_health/time_provider_registry_tests.dart';
import 'tests/balance_utils/compute_wallet_total_usd_tests.dart';
import 'tests/balance_utils/coins_state_usd_conversion_test.dart';
import 'tests/analytics/frame_gap_metrics_test.dart';
import 'tests/sorting/coin_sort_order_test.dart';
import 'tests/wallet/coins_bloc_balance_emit_test.dart';
import 'tests/wallet/mobile_coin_row_title_test.dart';
import 'tests/wallet/coins_repo_activation_wallet_race_test.dart';
import 'tests/services/legal_hosting_test.dart' as legal_hosting_test;
import 'views/wallets_manager/widgets/legal_document_gate_test.dart'
    as legal_document_gate_test;
import 'tests/services/legal_acceptance_test.dart';
import 'tests/services/legal_refresh_test.dart' as legal_refresh_test;
import 'bloc/trading_status/trading_status_service_test.dart'
    as trading_status_service_test;
import 'bloc/trading_status/trading_status_disabled_policy_test.dart'
    as trading_status_disabled_policy_test;
import 'views/wallets_manager/widgets/wallet_deleting_test.dart'
    as wallet_deleting_test;
import 'tests/wallet/legacy_native_wallet_migration_test.dart'
    as legacy_native_wallet_migration_test;
import 'tests/services/storage_persistence_gate_test.dart';
import 'tests/wallet/seed_backup_policy_test.dart';
import 'views/common/seed_backup_gate_test.dart';
import 'tests/analytics/onboarding_funnel_test.dart';
import 'tests/analytics/transaction_event_privacy_test.dart';
import 'tests/bitrefill/bitrefill_refund_url_test.dart';
import 'tests/bitrefill/bitrefill_wallet_binding_test.dart';
import 'tests/wallet/coin_details/coin_details_balance_confirmation_controller_test.dart';
import 'tests/wallet/coin_details/coin_details_balance_content_test.dart';
import 'tests/wallet/coin_details/gasless_consolidation_wizard_lifecycle_test.dart';
import 'tests/wallet/coin_details/kmd_rewards_logic_test.dart';
import 'tests/wallet/coin_details/receive_address_faucet_widget_test.dart';
import 'tests/wallet/coin_details/rewards_widget_test.dart';
import 'tests/wallet/coin_details/transaction_details_logic_test.dart';
import 'tests/wallet/coin_details/transaction_sanitize_custody_test.dart';
import 'tests/wallet/coin_details/transaction_history_bloc_test.dart';
import 'tests/wallet/coin_details/transaction_views_widget_test.dart';
import 'tests/wallet/coin_details/withdraw_form_bloc_test.dart';
import 'tests/wallet/coin_details/withdraw_form_confirm_receipt_test.dart';
import 'tests/wallet/coin_details/withdraw_form_fill_section_test.dart';
import 'tests/wallet/coin_details/withdraw_solana_unknown_status_test.dart'
    as withdraw_solana_unknown_status_test;
import 'tests/wallet/coin_details/coin_addresses_bloc_gasless_revalidation_test.dart';
import 'tests/wallet/coin_activation_state_bridge_test.dart';
import 'tests/auth/auth_bloc_test.dart';
import 'tests/wallet/wallet_operation_identity_test.dart';
import 'tests/wallet/wallet_data_loader_test.dart' as wallet_data_loader_test;
import 'tests/wallet/wallet_home/wallet_asset_picker_sheet_test.dart'
    as wallet_asset_picker_sheet_test;
import 'tests/wallet/wallet_home/wallet_home_assets_test.dart'
    as wallet_home_assets_test;
import 'tests/wallet/wallet_home/wallet_home_hero_test.dart'
    as wallet_home_hero_test;
import 'tests/wallet/wallet_home/wallet_home_logic_test.dart'
    as wallet_home_logic_test;
import 'tests/wallet/wallet_home/wallet_home_wide_test.dart'
    as wallet_home_wide_test;
import 'tests/design_system/app_palette_theme_test.dart'
    as app_palette_theme_test;
import 'tests/wallet/coins_bloc_activation_recovery_test.dart';
import 'tests/wallet/coins_bloc_pubkeys_retry_test.dart';
import 'tests/utils/convert_double_to_string_tests.dart';
import 'tests/utils/convert_fract_rat_tests.dart';
import 'tests/utils/double_to_string_tests.dart';
import 'tests/utils/format_list_balance_tests.dart';
import 'tests/utils/explorer_url_tests.dart';
import 'tests/utils/get_fiat_amount_tests.dart';
import 'tests/utils/get_usd_balance_tests.dart';
import 'tests/utils/ipfs_gateway_manager_test.dart';
import 'tests/utils/transaction_history/sanitize_transaction_tests.dart';

/// Run in terminal flutter test test_units/main.dart
/// More info at documentation "Unit and Widget testing" section
///
/// The GasFree suites need the feature compiled in, which it is by default.
/// A build that turns it off, or leaves `tronGaslessServiceProvider` empty,
/// fails every provider-identity check closed, and ~36 gas-free tests cannot
/// reach the states they assert. CI pins the values explicitly
/// (.github/workflows/unit-tests-on-pr.yml); to do the same locally:
///
/// ```sh
/// flutter test test_units/main.dart \
///   --dart-define=TRON_GASLESS_ENABLED=true \
///   --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true \
///   --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron \
///   --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird
/// ```
void main() {
  group('wallet_list_item_test', wallet_list_item_test.main);
  group('security_recovery_flow_test', security_recovery_flow_test.main);
  group('recovery_plates_test', recovery_plates_test.main);
  group('wallet_protection_states_test', wallet_protection_states_test.main);
  group('passkey_envelope_test', passkey_envelope_test.main);
  group(
    'passkey_credential_backend_test',
    passkey_credential_backend_test.main,
  );
  group(
    'wallet_protection_native_passkey_test',
    wallet_protection_native_passkey_test.main,
  );
  group(
    'linux_security_key_authenticator_test',
    linux_security_key_authenticator_test.main,
  );
  group('security_key_bridge_test', security_key_bridge_test.main);
  group('security_key_prompt_host_test', security_key_prompt_host_test.main);
  group('wallet_transfer_config_test', wallet_transfer_config_test.main);
  group('wallet_transfer_strings_test', wallet_transfer_strings_test.main);
  group(
    'read_wallet_transfer_secret_test',
    read_wallet_transfer_secret_test.main,
  );
  group('wallet_move_receive_test', wallet_move_receive_test.main);
  group('wallet_move_send_test', wallet_move_send_test.main);
  group(
    'wallet_transfer_entry_points_test',
    wallet_transfer_entry_points_test.main,
  );
  group('passkey_backup_section_test', passkey_backup_section_test.main);
  group('passkey_backup_setup_test', passkey_backup_setup_test.main);
  group('passkey_backup_restore_test', passkey_backup_restore_test.main);
  group('wallet_transfer_secret_test', wallet_transfer_secret_test.main);
  group('wallet_move_protocol_test', wallet_move_protocol_test.main);
  group('wallet_move_vector_test', wallet_move_vector_test.main);
  group('passkey_registration_test', passkey_registration_test.main);
  group('passkey_backup_record_test', passkey_backup_record_test.main);
  group('passkey_backup_service_test', passkey_backup_service_test.main);
  group('backup_stores_test', backup_stores_test.main);
  group('wallet_lock_screen_test', wallet_lock_screen_test.main);
  group('wallet_authorization_form_test', wallet_authorization_form_test.main);
  group('password_autofill_test', password_autofill_test.main);
  group('wallet_password_dialog_test', wallet_password_dialog_test.main);
  auth_setup_flow_test.main();
  wallet_protection_bloc_test.main();
  swap_submission_lock_test.main();
  wallet_credential_cleanup_test.main();
  wallet_access_service_test.main();
  wallet_access_rollback_test.main();
  artifact_privacy_test.main();
  update_bloc_dismissal_test.main();
  version_info_bloc_test.main();
  window_close_handler_test.main();
  group(
    'native_credential_backend_channel_test',
    native_credential_backend_channel_test.main,
  );
  native_credential_backend_linux_test.main();
  password_rotation_envelope_test.main();
  testRecoveryEvidence();
  managed_wallet_access_test.main();
  auth_accessibility_test.main();
  auth_recovery_accessibility_test.main();
  auth_settings_accessibility_test.main();
  web_credential_bridge_test.main();
  financial_operation_gate_test.main();
  app_lock_boundary_test.main();
  wallet_operation_gate_test.main();
  unlock_coordinator_test.main();
  wallet_display_name_section_test.main();
  passkey_replacement_section_tests.main();
  password_update_provider_tests.main();
  wallet_removal_section_tests.main();
  group('settings_menu_layout_test', settings_menu_layout_test.main);
  solana_build_config_test.main();
  solana_trade_dispatch_test.main();
  mm2_initialization_test.main();
  kdf_data_directory_test.main();
  prefetch_native_kdf_test.main();
  integration_test_runner_test.main();
  solana_trading_test.main();
  solana_atomic_lifecycle_test.main();
  diagnostic_artifacts_test.main();
  document_picker_only_test.main();
  guarded_file_saver_test.main();
  legacy_export_residue_test.main();
  safe_log_exporter_test.main();
  logger_privacy_test.main();
  app_feedback_wrapper_test.main();
  feedback_diagnostics_test.main();
  feedback_screenshot_privacy_test.main();
  group('capture_protected_test', capture_protected_test.main);
  group('windows_device_controls_test', windows_device_controls_test.main);
  secret_clipboard_test.main();
  secret_clipboard_platform_test.main();
  private_key_export_bloc_test.main();
  private_key_export_delivery_test.main();
  private_key_export_service_test.main();
  private_key_export_password_dialog_test.main();
  private_key_export_flow_test.main();
  seed_private_key_export_guard_test.main();
  contrast_test.main();
  theme_color_roles_test.main();
  notice_banner_test.main();
  reduced_motion_scope_test.main();
  auto_scroll_text_test.main();
  scale_down_or_scroll_test.main();
  app_error_handling_test.main();
  startup_failure_test.main();
  startup_failure_page_test.main();
  app_storage_test.main();
  fiat_provider_availability_test.main();
  legacy_migration_cleanup_plate_test.main();
  legacy_migration_compatibility_dialog_test.main();
  wallet_simple_import_test.main();
  seed_restore_passkey_prompt_test.main();
  group('App update:', () {
    testUpdateVersionCompare();
    testUpdateDownloadUri();
  });

  terms_consent_text_test.main();
  legal_agreement_bloc_test.main();
  inline_legal_acceptance_test.main();
  group('Formatters:', () {
    testCutTrailingZeros();
    testFormatListBalance();
    testFormatAmount();
    testToStringAmount();
    testLeadingZeros();
    testFormatDexAmount();
    testFiatFormat();
    testDecimalTextInputFormatter();
    testDurationFormat();
    testNumberWithoutExponent();
    testCompareToCex();
    testTruncateHash();
    testFormattedDate();
    //testTruncateDecimal();
  });

  group('Password:', () {
    testValidateRPCPassword();
    testcheckPasswordRequirements();
  });

  group('Sorting:', () {
    testSorting();
  });

  group('Utils:', () {
    testComputeWalletTotalUsd();
    testCoinsStateUsdConversion();
    // TODO: re-enable or migrate to the SDK
    testUsdBalanceFormatter();
    testGetFiatAmount();
    testCustomDoubleToString();
    testExplorerUrlHelpers();
    testRatToFracAndViseVersa();

    testDoubleToString();
    testSanitizeTransaction();
    testIpfsGatewayManager();
  });

  group('Helpers: ', () {
    testMaxMinRational();
    testCalculateBuyAmount();
    // TODO: re-enable or migrate to the SDK
    testGetTotal24Change();
    testGetTotalFee();
    testGetSellAmount();
    testUpdateSellAmount();
  });

  testTronGaslessPolicy();
  testCoinsRepoActivationWalletRace();

  group('Crypto:', () {
    testEncryptDataTool();
    testWalletFileFormat();
    testWalletFileCodec();
    testWalletFileVectors();
  });

  group('MyRecentSwaps:', () {
    testMyRecentSwapsResponse();
  });

  group('Dex trading safety:', () {
    testTradingEntitiesGuards();
    history_list_test.main();
    testOrderModelValidation();
  });

  group('SystemHealth: ', () {
    testHttpHeadTimeProvider();
    testSystemClockRepository();
    testHttpTimeProvider();
    testNtpTimeProvider();
    testTimeProviderRegistry();
  });

  group('CoinDetails:', () {
    testWithdrawFormBloc();
    testCoinDetailsBalanceConfirmationController();
    testCoinDetailsBalanceContent();
    testGaslessConsolidationWizardLifecycle();
    testWithdrawFormFillSection();
    testWithdrawFormConfirmReceipt();
    testTransactionDetailsLogic();
    testTransactionSanitizeCustody();
    testKmdRewardsLogic();
    testRewardsWidgets();
    testTransactionViewsWidgets();
    testTransactionHistoryBloc();
    testReceiveAddressFaucetWidgets();
  });

  testCoinActivationStateBridge();
  testAuthBloc();
  testWalletOperationIdentity();
  wallet_data_loader_test.main();
  wallet_asset_picker_sheet_test.main();
  wallet_home_assets_test.main();
  wallet_home_hero_test.main();
  wallet_home_logic_test.main();
  group('wallet_home_wide_test', wallet_home_wide_test.main);
  group('app_palette_theme_test', app_palette_theme_test.main);
  activated_coin_id_migration_test.testActivatedCoinIdMigration();
  nft_main_bloc_test.testNftMainBloc();
  nft_main_repo_test.testNftMainRepo();
  nft_supported_chains_test.testNftSupportedChains();
  nft_tabs_widget_test.testNftTabsWidget();
  testCoinsBlocActivationRecovery();
  testCoinsBlocPubkeysRetry();
  testCoinAddressesBlocGaslessRevalidation();
  testFrameGapMetrics();
  testCoinSortOrder();
  testCoinsBlocBalanceEmit();
  testMobileCoinRowTitle();
  testLegalAcceptance();
  legal_refresh_test.main();
  legal_hosting_test.main();
  legal_document_gate_test.main();
  wallet_import_by_file_test.main();
  trading_status_service_test.main();
  trading_status_disabled_policy_test.main();
  wallet_deleting_test.main();
  legacy_native_wallet_migration_test.main();
  testStoragePersistenceGate();
  testSeedBackupPolicy();
  testSeedBackupGate();
  testOnboardingFunnel();
  testTransactionEventPrivacy();
  testBitrefillRefundUrl();
  testBitrefillWalletBinding();

  // Previously unreachable suites. Each declares its own groups inside its
  // `main()`, so calling it here is equivalent to running the file directly.
  update_frequency_backoff_strategy_test.main();
  profit_loss_calculator_test.main();
  profit_loss_repository_test.main();
  asset_overview_bloc_test.main();
  group(
    'portfolio_growth_repository_test',
    portfolio_growth_repository_test.main,
  );
  group(
    'portfolio_profit_loss_views_test',
    portfolio_profit_loss_views_test.main,
  );
  legacy_app_settings_migration_service_test.main();
  formatters_test.main();
  remember_wallet_service_test.main();
  connect_wallet_button_test.main();
  app_dialog_test.main();
  analytics_test.main();
  firebase_config_test.main();
  firebase_analytics_api_test.main();
  custom_token_import_bloc_test.main();
  custom_token_import_repository_test.main();
  fiat_checkout_url_allowlist_test.main();
  fiat_default_preference_test.main();
  tron_fiat_mapping_test.main();
  fiat_provider_failure_test.main();
  fiat_provider_credentials_test.main();
  group(
    'withdraw_solana_unknown_status_test',
    withdraw_solana_unknown_status_test.main,
  );
  tron_gasless_provider_config_test.main();
  lifi_proxy_url_test.main();
  unified_swap_repository_test.main();
  unified_swap_bloc_test.main();
  unified_swap_catalog_bloc_test.main();
  swap_catalog_test.main();
  swap_failure_copy_test.main();
  swap_failure_copy_offers_test.main();
  swap_asset_picker_test.main();
  swap_quote_budget_test.main();
  swap_indicative_quote_test.main();
  swap_signed_out_repository_test.main();
  swap_signed_out_pricing_test.main();
  swap_signed_out_entry_test.main();
  swap_signed_out_cta_test.main();
  swap_slippage_test.main();
  swap_route_alias_test.main();
  swap_widgets_test.main();
  swap_ux_capture_test.main();
  wallet_swap_status_test.main();
  group('swap_surface_ui_waiting_test', swap_surface_ui_waiting_test.main);
  swap_bloc_preparation_test.main();
  swap_bloc_stream_test.main();
  swap_preferences_mode_test.main();
  swap_quote_stream_test.main();
  swap_accessibility_test.main();
  swap_history_repository_test.main();
  swap_shell_test.main();
  swap_shell_backup_notice_button_test.main();
  swap_shell_backup_notice_test.main();
  swap_shell_breakpoint_test.main();
  swap_fee_vs_impact_test.main();
  swap_provider_notice_test.main();
  swap_legal_gate_test.main();
  swap_execution_registry_test.main();
  swap_execution_bloc_test.main();
  swap_copy_test.main();
  swap_sources_test.main();
  swap_atomic_exact_price_test.main();
  swap_src_analytics_test.main();
  swap_src_atomic_limits_test.main();
  swap_src_atomic_quote_test.main();
  swap_src_models_test.main();
  swap_src_atomic_offers_test.main();
  swap_src_atomic_max_claim_test.main();
  swap_src_atomic_refund_test.main();
  swap_bloc_max_activation_test.main();
  swap_order_book_offers_test.main();
  unified_swap_repository_offers_test.main();
  swap_src_repository_test.main();
  swap_native_max_reserve_test.main();
  swap_src_routed_max_test.main();
  swap_routed_max_fees_test.main();
  swap_routed_funding_test.main();
  swap_release_integration_test.main();
  lifi_integrator_policy_test.main();
  prefetch_native_kdf_test.main();
  sdk_build_manifest_test.main();
  lifi_workflow_contract_test.main();
  swap_routed_payout_test.main();
  swap_src_routed_offer_test.main();
  swap_src_routed_quote_log_test.main();
  swap_src_routed_quote_test.main();
  swap_src_services_assets_test.main();
  swap_src_services_analytics_test.main();
  swap_src_services_session_test.main();
  swap_src_storage_test.main();
  swap_exec_atomic_delay_test.main();
  swap_exec_atomic_engine_test.main();
  swap_exec_atomic_executor_test.main();
  swap_exec_atomic_snapshot_test.main();
  swap_exec_atomic_timeouts_test.main();
  swap_exec_atomic_tracking_test.main();
  swap_exec_fix_maker_test.main();
  swap_exec_fix_orders_test.main();
  swap_exec_fix_registry_test.main();
  swap_exec_fix_services_test.main();
  swap_exec_fix_start_test.main();
  swap_exec_fix_tracking_test.main();
  swap_exec_handle_test.main();
  swap_exec_history_test.main();
  swap_exec_registry_test.main();
  swap_exec_registry_unanswered_test.main();
  swap_exec_routed_executor_test.main();
  swap_exec_routed_failure_test.main();
  swap_exec_routed_snapshot_test.main();
  swap_exec_values_test.main();
  swap_bloc_activity_test.main();
  swap_bloc_alternatives_test.main();
  swap_bloc_evaluation_test.main();
  swap_bloc_execution_test.main();
  swap_bloc_execution_live_test.main();
  swap_motion_effects_test.main();
  swap_motion_ambient_test.main();
  swap_timeline_motion_test.main();
  swap_step_pulse_test.main();
  swap_timeline_links_test.main();
  swap_screen_focus_test.main();
  swap_keep_open_copy_test.main();
  swap_exec_checks_test.main();
  swap_surface_ui_checked_test.main();
  swap_tab_signals_test.main();
  swap_refund_tone_test.main();
  swap_status_hero_motion_test.main();
  swap_surface_ui_moments_test.main();
  swap_exec_times_test.main();
  swap_surface_ui_time_test.main();
  swap_surface_ui_handoff_test.main();
  swap_common_ui_button_motion_test.main();
  swap_bloc_fix_doubt_test.main();
  swap_bloc_fix_review_test.main();
  swap_bloc_fix_timers_test.main();
  swap_bloc_intent_test.main();
  swap_bloc_max_silent_test.main();
  swap_bloc_offers_test.main();
  swap_bloc_opening_test.main();
  swap_bloc_review_test.main();
  swap_bloc_start_test.main();
  swap_bloc_start_path_test.main();
  swap_bloc_start_refund_test.main();
  swap_bloc_session_followups_test.main();
  swap_bloc_start_session_test.main();
  swap_submission_authorization_test.main();
  swap_bloc_timers_test.main();
  swap_bloc_validation_test.main();
  swap_bloc_values_test.main();
  swap_entry_ui_address_gate_test.main();
  swap_entry_ui_cards_test.main();
  swap_entry_ui_cta_side_test.main();
  swap_entry_ui_cta_test.main();
  group('swap_entry_delight_test', swap_entry_delight_test.main);
  group('swap_entry_ui_stability_test', swap_entry_ui_stability_test.main);
  group('swap_review_changes_test', swap_review_changes_test.main);
  group('swap_review_commit_test', swap_review_commit_test.main);
  swap_entry_ui_decimals_test.main();
  swap_entry_ui_failures_test.main();
  swap_entry_ui_fee_shortfall_test.main();
  swap_entry_ui_form_test.main();
  swap_entry_ui_max_announce_test.main();
  swap_entry_ui_messages_test.main();
  swap_entry_ui_offers_test.main();
  swap_entry_ui_options_test.main();
  swap_entry_ui_panel_start_test.main();
  swap_entry_ui_picker_flow_test.main();
  swap_entry_ui_picker_layout_test.main();
  swap_entry_ui_picker_test.main();
  swap_entry_ui_rate_limit_test.main();
  swap_entry_ui_review_details_test.main();
  swap_entry_ui_review_costs_test.main();
  swap_entry_ui_review_test.main();
  swap_entry_ui_slippage_test.main();
  swap_entry_ui_strip_test.main();
  swap_entry_ui_wallet_test.main();
  swap_mobile_layout_test.main();
  swap_surface_ui_actions_test.main();
  swap_surface_ui_activity_more_test.main();
  swap_surface_ui_activity_test.main();
  swap_surface_ui_cancel_test.main();
  swap_surface_ui_evidence_test.main();
  swap_surface_ui_failures_test.main();
  swap_surface_ui_link_errors_test.main();
  swap_surface_ui_link_schemes_test.main();
  swap_open_advanced_test.main();
  swap_surface_ui_links_test.main();
  swap_surface_ui_notices_test.main();
  swap_surface_ui_outcomes_test.main();
  swap_surface_ui_page_test.main();
  swap_surface_ui_progress_test.main();
  swap_surface_ui_running_test.main();
  swap_surface_ui_scope_test.main();
  swap_surface_ui_seen_test.main();
  swap_surface_ui_shell_test.main();
  swap_common_ui_actions_test.main();
  swap_common_ui_buttons_test.main();
  swap_common_ui_card_pair_test.main();
  swap_common_ui_content_test.main();
  swap_common_ui_details_test.main();
  swap_common_ui_failure_copy_test.main();
  swap_common_ui_fix_copy_test.main();
  swap_common_ui_fix_widgets_test.main();
  swap_common_ui_format_test.main();
  swap_common_ui_hero_test.main();
  swap_common_ui_issue_copy_test.main();
  swap_common_ui_layout_test.main();
  swap_common_ui_outcome_test.main();
  swap_common_ui_palette_test.main();
  swap_common_ui_recovery_test.main();
  swap_common_ui_sheet_scaffold_test.main();
  swap_common_ui_sheet_test.main();
  swap_common_ui_status_test.main();
  swap_common_ui_timeline_test.main();
  swap_wiring_app_root_test.main();
  swap_wiring_coin_page_test.main();
  swap_wiring_desktop_menu_test.main();
  swap_wiring_layout_test.main();
  swap_wiring_mobile_menu_test.main();
  swap_wiring_routed_entry_test.main();
  swap_wiring_router_test.main();
  swap_wiring_swap_data_test.main();
  swap_catalog_arrivals_test.main();
  swap_catalog_signed_out_test.main();
  swap_sign_in_form_test.main();
  swap_sign_in_layout_test.main();
  swap_sign_in_services_test.main();
  swap_sign_in_surface_test.main();
  table_utils_test.main();
  coins_table_item_key_test.main();
  swap_terminal_status_test.main();
  gasless_pending_transfer_panel_test.main();
  gasless_support_diagnostics_test.main();
  gasless_recovery_banner_scope_test.main();
  trezor_dialog_select_wallet_test.main();
  hardware_wallets_manager_test.main();
  wallet_login_test.main();
  wallet_login_unlock_lost_test.main();
  wallets_manager_entry_test.main();
  wallet_opened_elsewhere_test.main();
  wallets_manager_test.main();
}
