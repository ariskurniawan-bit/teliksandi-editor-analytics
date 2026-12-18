package EPrints::Plugin::Screen::EPMC::TeliksandiEditorAnalytics;

use strict;
use warnings;

use EPrints::Plugin::Screen::EPMC;
our @ISA = qw( EPrints::Plugin::Screen::EPMC );

sub new
{
	my( $class, %params ) = @_;

	my $self = $class->SUPER::new( %params );

	$self->{package_name} = 'teliksandi_editor_analytics';

	return $self;
}

sub _refresh_static_assets
{
	my( $self ) = @_;

	my $repo = $self->{repository} or return;
	my $base = $repo->config( "base_path" ) || "/usr/share/eprints3";
	my $arch_id = $repo->get_id;
	my $cmd = "$base/bin/generate_static";
	if( defined $arch_id && $arch_id =~ /^[A-Za-z0-9_-]+$/ && -x $cmd )
	{
		system( $cmd, $arch_id, "--quiet" );
	}
}

sub action_enable
{
	my( $self, $skip_reload ) = @_;

	$self->SUPER::action_enable( $skip_reload );
	$self->_refresh_static_assets() unless $skip_reload;
	$self->reload_config if !$skip_reload;
}

sub action_disable
{
	my( $self, $skip_reload ) = @_;

	$self->SUPER::action_disable( $skip_reload );
	$self->_refresh_static_assets() unless $skip_reload;
	$self->reload_config if !$skip_reload;
}

1;
