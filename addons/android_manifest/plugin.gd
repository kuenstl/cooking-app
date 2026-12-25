@tool
extends EditorPlugin

var _export_plugin: AndroidManifestExport


func _enter_tree() -> void:
	_export_plugin = AndroidManifestExport.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class AndroidManifestExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "AndroidManifest"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		# <queries> is not a permission. It only allows the app to see the speech engine of the tablet.
		# The AndroidX library adds an app-internal permission that this game does not need.
		return """
	<queries>
		<intent>
			<action android:name="android.intent.action.TTS_SERVICE" />
		</intent>
	</queries>
	<permission android:name="${applicationId}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION" tools:node="remove" />
	<uses-permission android:name="${applicationId}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION" tools:node="remove" />
"""
