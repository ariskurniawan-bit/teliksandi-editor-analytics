# ==============================================================================
# Teliksandi Editor Analytics (EPM: teliksandi_editor_analytics) Configuration
# Tracks Editor & Admin subject mapping, review approvals, returns, and metadata
# edits using Revision XML Diff (Option A) with indexed summary tables.
# ==============================================================================

$c->{teliksandi_editor_analytics} = {
	enabled             => 1,
	# By default, Admins see all editors while Editors see only their own stats.
	# Set to 1 if Editors should be allowed to view all editors' analytics too.
	editor_can_view_all => 0,
	subject_field       => "subjects",
	division_field      => "divisions",
};

$c->{plugins}->{"Teliksandi::EditorAnalytics"}->{params}->{disable} = 0;
$c->{plugins}->{"Screen::Admin::TeliksandiEditorAnalytics"}->{params}->{disable} = 0;
$c->{plugins}->{"Screen::EPMC::TeliksandiEditorAnalytics"}->{params}->{disable} = 0;
