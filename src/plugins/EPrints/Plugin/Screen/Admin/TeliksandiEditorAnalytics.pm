package EPrints::Plugin::Screen::Admin::TeliksandiEditorAnalytics;

use strict;
use warnings;

use EPrints::Plugin::Screen;
our @ISA = qw( EPrints::Plugin::Screen );

sub new
{
	my( $class, %params ) = @_;

	my $self = $class->SUPER::new( %params );

	$self->{appears} = [
		{
			place    => "admin_actions_system",
			position => 1280,
		},
		{
			place    => "key_tools",
			position => 550,
		},
	];

	return $self;
}

sub _viewer_role
{
	my( $self ) = @_;
	my $repo = $self->{repository} || $self->{session};
	return "" unless $repo;
	my $user = eval { $repo->current_user };
	return "" unless defined $user;

	my $utype = $user->get_value( "usertype" ) || "";
	return "admin"  if $utype eq "admin" || $self->allow( "config/edit/perl" );
	return "editor" if $utype eq "editor" || $self->allow( "editorial_review" );
	return "";
}

sub can_be_viewed
{
	my( $self ) = @_;
	return $self->_viewer_role() ne "" ? 1 : 0;
}

sub render
{
	my( $self ) = @_;

	my $repo = $self->{repository} || $self->{session};
	my $frag = $repo->make_doc_fragment;

	my $user = eval { $repo->current_user };
	my $role = $self->_viewer_role();
	my $uid  = defined($user) ? int($user->get_id) : 0;
	my $cfg  = $repo->config( "teliksandi_editor_analytics" ) || {};
	my $can_view_all = ($role eq "admin" || $cfg->{editor_can_view_all}) ? "1" : "0";

	my $rel_path = $repo->config( "rel_path" ) || "";
	$rel_path =~ s{/*$}{};
	my $rel_cgi = $repo->config( "rel_cgipath" ) || ($rel_path . "/cgi");
	$rel_cgi =~ s{/*$}{};

	my $lang_id = eval { $repo->get_langid } || "en";

	my $root = $repo->make_element(
		"div",
		id                  => "ts-ea-root",
		class               => "ts-ea-wrap",
		"data-api"          => "$rel_cgi/teliksandi_editor_analytics_data",
		"data-role"         => $role,
		"data-can-view-all" => $can_view_all,
		"data-uid"          => "$uid",
		"data-relpath"      => $rel_path,
		"data-eprints-lang" => $lang_id,
	);
	$root->appendChild( $repo->make_text( "Loading Editor Analytics..." ) );
	$frag->appendChild( $root );

	$frag->appendChild( $repo->make_element(
		"script",
		type => "text/javascript",
		src  => "$rel_path/javascript/teliksandi_editor_analytics.js?v=1.0.0",
	) );

	return $frag;
}

1;
