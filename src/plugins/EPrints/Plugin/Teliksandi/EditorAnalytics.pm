package EPrints::Plugin::Teliksandi::EditorAnalytics;

use strict;
use warnings;
use Fcntl qw(:flock);
use JSON ();
use POSIX qw( strftime );

use EPrints::Plugin;
our @ISA = qw( EPrints::Plugin );

sub new
{
	my( $class, %params ) = @_;
	my $self = $class->SUPER::new( %params );
	$self->{name} = "Teliksandi Editor Analytics Engine";
	$self->{visible} = "all";
	return $self;
}

sub _dbh
{
	my( $self ) = @_;
	my $repo = $self->{repository} || $self->{session};
	return $repo->get_database->{dbh};
}

sub ensure_tables
{
	my( $self ) = @_;
	my $dbh = $self->_dbh();

	$dbh->do(q{
		CREATE TABLE IF NOT EXISTS teliksandi_ea_events (
			historyid INT NOT NULL PRIMARY KEY,
			userid INT NOT NULL,
			usertype VARCHAR(32) NOT NULL DEFAULT '',
			eprintid INT NOT NULL,
			revision INT NOT NULL DEFAULT 0,
			action_type VARCHAR(24) NOT NULL,
			event_date DATE NOT NULL,
			event_year SMALLINT NOT NULL,
			event_month CHAR(7) NOT NULL,
			division_id VARCHAR(128) NOT NULL DEFAULT '',
			fields_changed VARCHAR(255) NOT NULL DEFAULT '',
			diff_source VARCHAR(24) NOT NULL DEFAULT '',
			KEY idx_ea_ev_user_date (userid, event_date),
			KEY idx_ea_ev_date_act (event_date, action_type),
			KEY idx_ea_ev_year_act (event_year, action_type),
			KEY idx_ea_ev_eprint (eprintid, action_type),
			KEY idx_ea_ev_div (division_id, event_date)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	});

	$dbh->do(q{
		CREATE TABLE IF NOT EXISTS teliksandi_ea_subjects (
			id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
			historyid INT NOT NULL,
			userid INT NOT NULL,
			eprintid INT NOT NULL,
			subjectid VARCHAR(128) NOT NULL,
			change_type VARCHAR(16) NOT NULL,
			event_date DATE NOT NULL,
			event_year SMALLINT NOT NULL,
			division_id VARCHAR(128) NOT NULL DEFAULT '',
			KEY idx_ea_sub_user_date (userid, event_date),
			KEY idx_ea_sub_sub_date (subjectid, event_date),
			KEY idx_ea_sub_type_date (change_type, event_date),
			KEY idx_ea_sub_eprint (eprintid),
			KEY idx_ea_sub_hist (historyid),
			UNIQUE KEY uq_ea_sub (historyid, subjectid, change_type)
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	});

	$dbh->do(q{
		CREATE TABLE IF NOT EXISTS teliksandi_ea_state (
			state_key VARCHAR(64) NOT NULL PRIMARY KEY,
			state_val VARCHAR(255) NOT NULL DEFAULT ''
		) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
	});
}

sub _get_state
{
	my( $self ) = @_;
	my $dbh = $self->_dbh();
	my %state;
	my $sth = $dbh->prepare("SELECT state_key, state_val FROM teliksandi_ea_state");
	$sth->execute();
	while( my ($k, $v) = $sth->fetchrow_array )
	{
		$state{$k} = $v;
	}
	$sth->finish();
	return \%state;
}

sub _set_state
{
	my( $self, %kv ) = @_;
	my $dbh = $self->_dbh();
	my $sth = $dbh->prepare("REPLACE INTO teliksandi_ea_state (state_key, state_val) VALUES (?, ?)");
	for my $k (keys %kv)
	{
		$sth->execute( $k, defined($kv{$k}) ? "$kv{$k}" : "" );
	}
	$sth->finish();
}

sub _revision_path
{
	my( $self, $docs_path, $eprintid, $rev ) = @_;
	return unless defined $docs_path && $eprintid && $rev && $rev > 0;
	my $p1 = int( $eprintid / 1000000 ) % 100;
	my $p2 = int( $eprintid / 10000 ) % 100;
	my $p3 = int( $eprintid / 100 ) % 100;
	my $p4 = $eprintid % 100;
	return sprintf( "%s/disk0/%02d/%02d/%02d/%02d/revisions/%d.xml", $docs_path, $p1, $p2, $p3, $p4, $rev );
}

sub _read_rev_subjects
{
	my( $self, $docs_path, $eprintid, $rev, $cache ) = @_;
	return undef unless defined $rev && $rev > 0;

	my $ck = "$eprintid:$rev";
	if( exists $cache->{$ck} )
	{
		return $cache->{$ck};
	}

	if( scalar(keys %$cache) > 15000 )
	{
		%$cache = ();
	}

	my $path = $self->_revision_path( $docs_path, $eprintid, $rev );
	if( !defined($path) || !-r $path )
	{
		$cache->{$ck} = undef;
		return undef;
	}

	my $fh;
	if( !open( $fh, "<:raw", $path ) )
	{
		$cache->{$ck} = undef;
		return undef;
	}
	local $/;
	my $raw = <$fh>;
	close( $fh );

	my %seen;
	my @subs;
	if( defined($raw) && $raw =~ m#<subjects\b[^>]*>(.*?)</subjects>#is )
	{
		my $block = $1;
		while( $block =~ m#<item\b[^>]*>([^<]+)</item>#gis )
		{
			my $sid = $1;
			$sid =~ s/&amp;/&/g;
			$sid =~ s/&lt;/</g;
			$sid =~ s/&gt;/>/g;
			$sid =~ s/^\s+|\s+$//g;
			next if $sid eq "" || $seen{$sid}++;
			push @subs, $sid;
		}
	}

	$cache->{$ck} = \@subs;
	return \@subs;
}

sub _classify_action
{
	my( $action, $details, $subject_field ) = @_;
	$action = "" unless defined $action;
	$details = "" unless defined $details;
	$subject_field ||= "subjects";

	if( $action eq "modify" )
	{
		for my $f ( split /\|/, $details )
		{
			$f =~ s/^\s+|\s+$//g;
			return "subject_edit" if $f eq $subject_field;
		}
		return "meta_edit";
	}
	return "approve" if $action eq "move_buffer_to_archive";
	return "return"  if $action eq "move_buffer_to_inbox";
	return "retire"  if $action eq "move_archive_to_deletion" || $action eq "move_archive_to_buffer";
	return "";
}

sub _flush_events
{
	my( $dbh, $rows ) = @_;
	return unless @$rows;
	my $placeholders = join( ",", ("(?,?,?,?,?,?,?,?,?,?,?,?)") x scalar(@$rows) );
	my @bind;
	for my $r (@$rows)
	{
		push @bind, @$r;
	}
	my $sql = "INSERT IGNORE INTO teliksandi_ea_events "
		. "(historyid,userid,usertype,eprintid,revision,action_type,event_date,event_year,event_month,division_id,fields_changed,diff_source) "
		. "VALUES $placeholders";
	my $sth = $dbh->prepare($sql);
	$sth->execute(@bind);
	$sth->finish();
	@$rows = ();
}

sub _flush_subjects
{
	my( $dbh, $rows ) = @_;
	return unless @$rows;
	my $placeholders = join( ",", ("(?,?,?,?,?,?,?,?)") x scalar(@$rows) );
	my @bind;
	for my $r (@$rows)
	{
		push @bind, @$r;
	}
	my $sql = "INSERT IGNORE INTO teliksandi_ea_subjects "
		. "(historyid,userid,eprintid,subjectid,change_type,event_date,event_year,division_id) "
		. "VALUES $placeholders";
	my $sth = $dbh->prepare($sql);
	$sth->execute(@bind);
	$sth->finish();
	@$rows = ();
}

sub sync_history
{
	my( $self, %opts ) = @_;
	my $repo = $self->{repository} || $self->{session};
	my $dbh  = $self->_dbh();
	my $cfg  = $repo->config( "teliksandi_editor_analytics" ) || {};

	my $t0 = time();
	my $var_path = $repo->config( "variables_path" ) || ($repo->config( "archiveroot" ) . "/var");
	my $lock_file = "$var_path/teliksandi_editor_analytics.lock";
	my $lock_fh;
	if( open( $lock_fh, ">", $lock_file ) )
	{
		if( !flock( $lock_fh, LOCK_EX | LOCK_NB ) )
		{
			close( $lock_fh );
			return { ok => 0, locked => 1, message => "Another sync is already running." };
		}
	}

	my $rebuild = $opts{rebuild} ? 1 : 0;
	my $verbose = $opts{verbose} ? 1 : 0;

	if( $rebuild )
	{
		$dbh->do("DROP TABLE IF EXISTS teliksandi_ea_subjects");
		$dbh->do("DROP TABLE IF EXISTS teliksandi_ea_events");
	}
	$self->ensure_tables();

	my $subject_field = $cfg->{subject_field} || "subjects";
	my $div_field = $cfg->{division_field} || "divisions";
	my $ep_ds = $repo->dataset( "eprint" );
	$subject_field = "subjects" unless $ep_ds->has_field( $subject_field );
	my $has_divisions = $ep_ds->has_field( $div_field ) ? 1 : 0;
	my $docs_path = $repo->config( "documents_path" ) || ($repo->config( "archiveroot" ) . "/documents");

	my $state = $self->_get_state();
	my $since_id = $rebuild ? 0 : int($state->{last_historyid} || 0);

	# Load staff accounts (editor + admin)
	my %staff_role;
	my $sth_u = $dbh->prepare("SELECT userid, usertype FROM user WHERE usertype IN ('editor', 'admin')");
	$sth_u->execute();
	while( my ($uid, $utype) = $sth_u->fetchrow_array )
	{
		$staff_role{$uid} = $utype;
	}
	$sth_u->finish();

	return { ok => 1, processed => 0, message => "No editor/admin accounts found" } unless %staff_role;

	# Preload primary division per eprint
	my %ep_div;
	if( $has_divisions )
	{
		my $div_tbl = "eprint_" . $div_field;
		my $sth_d = eval {
			my $s = $dbh->prepare("SELECT eprintid, $div_field FROM $div_tbl WHERE pos = 0 OR pos IS NULL");
			$s->execute();
			$s;
		};
		if( $sth_d )
		{
			while( my ($epid, $did) = $sth_d->fetchrow_array )
			{
				next unless defined $did && $did ne "";
				$ep_div{$epid} ||= $did;
			}
			$sth_d->finish();
		}
	}

	# Preload fallback eprint subjects (only needed when revision XML is absent)
	my %ep_final_subs;
	my $sub_tbl = "eprint_" . $subject_field;
	my $sth_es = eval {
		my $s = $dbh->prepare("SELECT eprintid, $subject_field FROM $sub_tbl");
		$s->execute();
		$s;
	};
	if( $sth_es )
	{
		while( my ($epid, $sid) = $sth_es->fetchrow_array )
		{
			next unless defined $sid && $sid ne "";
			push @{ $ep_final_subs{$epid} }, $sid;
		}
		$sth_es->finish();
	}

	my $uid_in = join( ",", map { int($_) } keys %staff_role );
	my $sql = "SELECT h.historyid, h.userid, h.objectid, h.revision, "
		. "h.timestamp_year, h.timestamp_month, h.timestamp_day, h.action, h.details "
		. "FROM history h "
		. "WHERE h.historyid > ? AND h.datasetid = 'eprint' AND h.userid IN ($uid_in) "
		. "ORDER BY h.historyid ASC";

	my $sth = $dbh->prepare( $sql );
	$sth->execute( $since_id );

	my %rev_cache;
	my @ev_batch;
	my @sub_batch;
	my $max_id = $since_id;
	my $processed = 0;
	my $subject_events = 0;
	my $xml_diff_hits = 0;
	my $fallback_hits = 0;
	my $subject_rows_written = 0;

	$dbh->do("SET autocommit=0");
	while( my ($hid, $uid, $epid, $rev, $yr, $mo, $dy, $act, $details) = $sth->fetchrow_array )
	{
		$max_id = $hid if $hid > $max_id;
		next unless defined $epid && $epid > 0;
		my $atype = _classify_action( $act, $details, $subject_field );
		next unless $atype ne "";

		$yr = int($yr || 0);
		next if $yr < 1990 || $yr > 2100;
		$mo = int($mo || 1); $mo = 1 if $mo < 1 || $mo > 12;
		$dy = int($dy || 1); $dy = 1 if $dy < 1 || $dy > 31;

		my $ev_date  = sprintf( "%04d-%02d-%02d", $yr, $mo, $dy );
		my $ev_month = sprintf( "%04d-%02d", $yr, $mo );
		my $div_id   = $ep_div{$epid} || "";
		$rev         = int($rev || 0);

		my $fields_str = defined($details) ? $details : "";
		$fields_str = substr($fields_str, 0, 250) if length($fields_str) > 250;
		$fields_str =~ s/[\r\n]+/ /g;

		my $diff_src = "";
		if( $atype eq "subject_edit" )
		{
			$subject_events++;
			my $cur_subs = $self->_read_rev_subjects( $docs_path, $epid, $rev, \%rev_cache );
			if( defined $cur_subs )
			{
				my $prev_subs;
				if( $rev > 1 )
				{
					for my $back (1, 2, 3)
					{
						last if $rev - $back < 1;
						$prev_subs = $self->_read_rev_subjects( $docs_path, $epid, $rev - $back, \%rev_cache );
						last if defined $prev_subs;
					}
				}
				if( defined $prev_subs )
				{
					$diff_src = "xml_diff";
					$xml_diff_hits++;
					my %prev_set = map { $_ => 1 } @$prev_subs;
					my %cur_set  = map { $_ => 1 } @$cur_subs;

					for my $sid (@$cur_subs)
					{
						next if $prev_set{$sid};
						push @sub_batch, [ $hid, $uid, $epid, $sid, "added", $ev_date, $yr, $div_id ];
						$subject_rows_written++;
					}
					for my $sid (@$prev_subs)
					{
						next if $cur_set{$sid};
						push @sub_batch, [ $hid, $uid, $epid, $sid, "removed", $ev_date, $yr, $div_id ];
						$subject_rows_written++;
					}
				}
				else
				{
					$diff_src = "xml_snapshot";
					$xml_diff_hits++;
					for my $sid (@$cur_subs)
					{
						push @sub_batch, [ $hid, $uid, $epid, $sid, "added", $ev_date, $yr, $div_id ];
						$subject_rows_written++;
					}
				}
			}
			else
			{
				$diff_src = "eprint_final";
				$fallback_hits++;
				my $fsubs = $ep_final_subs{$epid} || [];
				for my $sid (@$fsubs)
				{
					push @sub_batch, [ $hid, $uid, $epid, $sid, "final_fallback", $ev_date, $yr, $div_id ];
					$subject_rows_written++;
				}
			}
		}

		push @ev_batch, [
			$hid, $uid, ($staff_role{$uid} || "editor"), $epid, $rev,
			$atype, $ev_date, $yr, $ev_month, $div_id, $fields_str, $diff_src
		];
		$processed++;

		if( @ev_batch >= 1000 )
		{
			_flush_events( $dbh, \@ev_batch );
		}
		if( @sub_batch >= 1000 )
		{
			_flush_subjects( $dbh, \@sub_batch );
		}
		if( ($processed % 2000) == 0 )
		{
			_flush_events( $dbh, \@ev_batch )   if @ev_batch;
			_flush_subjects( $dbh, \@sub_batch ) if @sub_batch;
			$dbh->do("COMMIT");
		}
	}
	$sth->finish();

	_flush_events( $dbh, \@ev_batch )   if @ev_batch;
	_flush_subjects( $dbh, \@sub_batch ) if @sub_batch;
	$dbh->do("COMMIT");
	$dbh->do("SET autocommit=1");

	my $now_str = strftime( "%Y-%m-%d %H:%M:%S UTC", gmtime() );
	my ($tot_ev)  = $dbh->selectrow_array("SELECT COUNT(*) FROM teliksandi_ea_events");
	my ($tot_sub) = $dbh->selectrow_array("SELECT COUNT(*) FROM teliksandi_ea_subjects");

	$self->_set_state(
		last_historyid       => $max_id,
		last_sync_at         => $now_str,
		total_events         => int($tot_ev || 0),
		total_subject_rows   => int($tot_sub || 0),
		last_xml_diff_hits   => $xml_diff_hits,
		last_fallback_hits   => $fallback_hits,
	);
	close( $lock_fh ) if $lock_fh;

	my $elapsed = time() - $t0;
	if( $verbose )
	{
		print "Teliksandi Editor Analytics sync done in ${elapsed}s | new_events=$processed | "
			. "subject_events=$subject_events (xml_diff=$xml_diff_hits, fallback=$fallback_hits) | "
			. "subject_rows_written=$subject_rows_written | total_events=$tot_ev | last_historyid=$max_id\n";
	}

	return {
		ok                   => 1,
		elapsed_sec          => $elapsed,
		processed            => $processed,
		subject_events       => $subject_events,
		xml_diff_hits        => $xml_diff_hits,
		fallback_hits        => $fallback_hits,
		subject_rows_written => $subject_rows_written,
		total_events         => int($tot_ev || 0),
		total_subject_rows   => int($tot_sub || 0),
		last_historyid       => $max_id,
		last_sync_at         => $now_str,
	};
}

sub _load_lookup_names
{
	my( $self, $subject_field, $div_field ) = @_;
	my $repo = $self->{repository} || $self->{session};
	my $dbh = $self->_dbh();

	my %sub_names;
	my $sth_s = eval {
		my $s = $dbh->prepare("SELECT subjectid, name_name FROM subject_name_name ORDER BY pos ASC");
		$s->execute();
		$s;
	};
	if( $sth_s )
	{
		while( my ($sid, $nm) = $sth_s->fetchrow_array )
		{
			$sub_names{$sid} ||= $nm if defined $nm && $nm ne "";
		}
		$sth_s->finish();
	}

	my %staff;
	my $sth_u = $dbh->prepare(
		"SELECT userid, username, usertype, name_given, name_family FROM user WHERE usertype IN ('editor','admin') ORDER BY usertype, name_given, username"
	);
	$sth_u->execute();
	while( my ($uid, $uname, $utype, $g, $f) = $sth_u->fetchrow_array )
	{
		my $full = join(" ", grep { defined($_) && $_ ne "" } ($g, $f));
		$full = $uname if $full eq "";
		$staff{$uid} = {
			userid   => int($uid),
			username => $uname || "",
			usertype => $utype || "editor",
			name     => $full,
		};
	}
	$sth_u->finish();

	return ( \%sub_names, \%staff );
}

sub _build_filters
{
	my( $self, $params ) = @_;
	$params ||= {};

	my @ev_where = ("1=1");
	my @ev_bind;
	my @sub_where = ("1=1");
	my @sub_bind;

	if( defined $params->{userid} && $params->{userid} =~ /^\d+$/ && int($params->{userid}) > 0 )
	{
		push @ev_where, "e.userid = ?";
		push @ev_bind, int($params->{userid});
		push @sub_where, "s.userid = ?";
		push @sub_bind, int($params->{userid});
	}
	if( defined $params->{role} && $params->{role} =~ /^(editor|admin)$/ )
	{
		push @ev_where, "e.usertype = ?";
		push @ev_bind, $params->{role};
		push @sub_where, "u.usertype = ?";
		push @sub_bind, $params->{role};
	}
	if( defined $params->{date_from} && $params->{date_from} =~ /^\d{4}-\d{2}-\d{2}$/ )
	{
		push @ev_where, "e.event_date >= ?";
		push @ev_bind, $params->{date_from};
		push @sub_where, "s.event_date >= ?";
		push @sub_bind, $params->{date_from};
	}
	if( defined $params->{date_to} && $params->{date_to} =~ /^\d{4}-\d{2}-\d{2}$/ )
	{
		push @ev_where, "e.event_date <= ?";
		push @ev_bind, $params->{date_to};
		push @sub_where, "s.event_date <= ?";
		push @sub_bind, $params->{date_to};
	}
	if( defined $params->{division} && $params->{division} ne "" && $params->{division} ne "all" )
	{
		push @ev_where, "e.division_id = ?";
		push @ev_bind, $params->{division};
		push @sub_where, "s.division_id = ?";
		push @sub_bind, $params->{division};
	}

	my $ctype = $params->{change_type} || "added_or_fallback";
	if( $ctype eq "added" )
	{
		push @sub_where, "s.change_type = 'added'";
	}
	elsif( $ctype eq "removed" )
	{
		push @sub_where, "s.change_type = 'removed'";
	}
	elsif( $ctype eq "added_or_fallback" )
	{
		push @sub_where, "s.change_type IN ('added','final_fallback')";
	}

	return (
		ev_sql   => join(" AND ", @ev_where),
		ev_bind  => \@ev_bind,
		sub_sql  => join(" AND ", @sub_where),
		sub_bind => \@sub_bind,
	);
}

sub query_dashboard
{
	my( $self, %params ) = @_;
	my $repo = $self->{repository} || $self->{session};
	my $dbh  = $self->_dbh();
	my $cfg  = $repo->config( "teliksandi_editor_analytics" ) || {};

	$self->ensure_tables();
	my $state = $self->_get_state();

	my $subject_field = $cfg->{subject_field} || "subjects";
	my $div_field     = $cfg->{division_field} || "divisions";
	my ($sub_names, $staff) = $self->_load_lookup_names( $subject_field, $div_field );

	my %f = $self->_build_filters( \%params );
	my $ev_where  = $f{ev_sql};
	my @ev_bind   = @{ $f{ev_bind} };
	my $sub_where = $f{sub_sql};
	my @sub_bind  = @{ $f{sub_bind} };

	my $sub_q = defined($params{subject_q}) ? $params{subject_q} : "";
	$sub_q =~ s/^\s+|\s+$//g;

	# 1. Summary KPIs
	my $sth_sum = $dbh->prepare(
		"SELECT "
		. "SUM(CASE WHEN e.action_type='subject_edit' THEN 1 ELSE 0 END) AS subject_edits, "
		. "COUNT(DISTINCT CASE WHEN e.action_type='subject_edit' THEN e.eprintid ELSE NULL END) AS unique_items_subjected, "
		. "SUM(CASE WHEN e.action_type='approve' THEN 1 ELSE 0 END) AS approves, "
		. "SUM(CASE WHEN e.action_type='return' THEN 1 ELSE 0 END) AS returns, "
		. "SUM(CASE WHEN e.action_type='meta_edit' THEN 1 ELSE 0 END) AS meta_edits, "
		. "COUNT(DISTINCT e.userid) AS active_editors "
		. "FROM teliksandi_ea_events e WHERE $ev_where"
	);
	$sth_sum->execute( @ev_bind );
	my ($s_edits, $u_items, $approves, $returns, $m_edits, $act_ed) = $sth_sum->fetchrow_array;
	$sth_sum->finish();

	my $sub_q_sql = "";
	my @sub_q_bind = @sub_bind;
	if( $sub_q ne "" )
	{
		$sub_q_sql = " AND (s.subjectid LIKE ? OR sn.name_name LIKE ?)";
		push @sub_q_bind, "%$sub_q%", "%$sub_q%";
	}

	my $sth_ssum = $dbh->prepare(
		"SELECT COUNT(*), COUNT(DISTINCT s.subjectid), COUNT(DISTINCT s.eprintid) "
		. "FROM teliksandi_ea_subjects s "
		. "JOIN user u ON s.userid = u.userid "
		. ($sub_q ne "" ? "LEFT JOIN subject_name_name sn ON s.subjectid = sn.subjectid AND sn.pos = 0 " : "")
		. "WHERE $sub_where $sub_q_sql"
	);
	$sth_ssum->execute( @sub_q_bind );
	my ($sub_assigns, $uniq_subs, $sub_q_items) = $sth_ssum->fetchrow_array;
	$sth_ssum->finish();

	# 2. Per-Editor Breakdown
	my %ed_sub_stats;
	my $sth_es = $dbh->prepare(
		"SELECT s.userid, COUNT(*) AS assign_cnt, COUNT(DISTINCT s.subjectid) AS uniq_sub_cnt "
		. "FROM teliksandi_ea_subjects s "
		. "JOIN user u ON s.userid = u.userid "
		. ($sub_q ne "" ? "LEFT JOIN subject_name_name sn ON s.subjectid = sn.subjectid AND sn.pos = 0 " : "")
		. "WHERE $sub_where $sub_q_sql GROUP BY s.userid"
	);
	$sth_es->execute( @sub_q_bind );
	while( my ($uid, $acnt, $uscnt) = $sth_es->fetchrow_array )
	{
		$ed_sub_stats{$uid} = { assigns => int($acnt || 0), unique_subjects => int($uscnt || 0) };
	}
	$sth_es->finish();

	my @editors_out;
	my $sth_ed = $dbh->prepare(
		"SELECT e.userid, "
		. "SUM(CASE WHEN e.action_type='subject_edit' THEN 1 ELSE 0 END) AS subject_edits, "
		. "COUNT(DISTINCT CASE WHEN e.action_type='subject_edit' THEN e.eprintid ELSE NULL END) AS unique_items_subjected, "
		. "SUM(CASE WHEN e.action_type='approve' THEN 1 ELSE 0 END) AS approves, "
		. "SUM(CASE WHEN e.action_type='return' THEN 1 ELSE 0 END) AS returns, "
		. "SUM(CASE WHEN e.action_type='meta_edit' THEN 1 ELSE 0 END) AS meta_edits, "
		. "MAX(e.event_date) AS last_active "
		. "FROM teliksandi_ea_events e WHERE $ev_where "
		. "GROUP BY e.userid ORDER BY unique_items_subjected DESC, approves DESC"
	);
	$sth_ed->execute( @ev_bind );
	while( my ($uid, $se, $ui, $ap, $rt, $me, $la) = $sth_ed->fetchrow_array )
	{
		my $uinfo = $staff->{$uid} || { userid => int($uid), username => "user#$uid", name => "User #$uid", usertype => "editor" };
		my $ss = $ed_sub_stats{$uid} || { assigns => 0, unique_subjects => 0 };
		push @editors_out, {
			userid                 => int($uid),
			username               => $uinfo->{username},
			name                   => $uinfo->{name},
			usertype               => $uinfo->{usertype},
			unique_items_subjected => int($ui || 0),
			subject_edits          => int($se || 0),
			subject_assignments    => $ss->{assigns},
			unique_subjects        => $ss->{unique_subjects},
			approves               => int($ap || 0),
			returns                => int($rt || 0),
			meta_edits             => int($me || 0),
			last_active            => $la || "",
		};
	}
	$sth_ed->finish();

	# 3. Monthly Trend (last 24 active months matching filters)
	my @trend;
	my $sth_tr = $dbh->prepare(
		"SELECT e.event_month, "
		. "COUNT(DISTINCT CASE WHEN e.action_type='subject_edit' THEN e.eprintid ELSE NULL END) AS items_subjected, "
		. "SUM(CASE WHEN e.action_type='approve' THEN 1 ELSE 0 END) AS approves, "
		. "SUM(CASE WHEN e.action_type='return' THEN 1 ELSE 0 END) AS returns "
		. "FROM teliksandi_ea_events e WHERE $ev_where "
		. "GROUP BY e.event_month ORDER BY e.event_month DESC LIMIT 24"
	);
	$sth_tr->execute( @ev_bind );
	while( my ($ym, $it, $ap, $rt) = $sth_tr->fetchrow_array )
	{
		push @trend, {
			month           => $ym,
			items_subjected => int($it || 0),
			approves        => int($ap || 0),
			returns         => int($rt || 0),
		};
	}
	$sth_tr->finish();
	@trend = reverse @trend;

	# 4. Subject x Editor Mapping (Top 250 pairs matching filters)
	my @sub_map;
	my $sth_sm = $dbh->prepare(
		"SELECT s.userid, s.subjectid, s.change_type, COUNT(*) AS action_count, COUNT(DISTINCT s.eprintid) AS unique_items, MAX(s.event_date) AS last_date "
		. "FROM teliksandi_ea_subjects s "
		. "JOIN user u ON s.userid = u.userid "
		. ($sub_q ne "" ? "LEFT JOIN subject_name_name sn ON s.subjectid = sn.subjectid AND sn.pos = 0 " : "")
		. "WHERE $sub_where $sub_q_sql "
		. "GROUP BY s.userid, s.subjectid, s.change_type "
		. "ORDER BY unique_items DESC, action_count DESC LIMIT 250"
	);
	$sth_sm->execute( @sub_q_bind );
	while( my ($uid, $sid, $ct, $ac, $uc, $ld) = $sth_sm->fetchrow_array )
	{
		my $uinfo = $staff->{$uid} || { username => "user#$uid", name => "User #$uid", usertype => "editor" };
		push @sub_map, {
			userid       => int($uid),
			username     => $uinfo->{username},
			editor_name  => $uinfo->{name},
			subjectid    => $sid,
			subject_name => $sub_names->{$sid} || $sid,
			change_type  => $ct,
			action_count => int($ac || 0),
			unique_items => int($uc || 0),
			last_date    => $ld || "",
		};
	}
	$sth_sm->finish();

	# 5. Paginated Item Drill-Down Log (page size 30)
	my $page = int($params{page} || 1);
	$page = 1 if $page < 1;
	my $per_page = 30;
	my $offset = ($page - 1) * $per_page;

	my $act_filter = $params{action_type} || "subject_edit";
	my @log_where = ($ev_where);
	my @log_bind  = @ev_bind;
	if( $act_filter =~ /^(subject_edit|approve|return|meta_edit|retire)$/ )
	{
		push @log_where, "e.action_type = ?";
		push @log_bind, $act_filter;
	}
	if( $sub_q ne "" )
	{
		push @log_where, "EXISTS (SELECT 1 FROM teliksandi_ea_subjects sx LEFT JOIN subject_name_name snx ON sx.subjectid = snx.subjectid AND snx.pos = 0 WHERE sx.historyid = e.historyid AND (sx.subjectid LIKE ? OR snx.name_name LIKE ?))";
		push @log_bind, "%$sub_q%", "%$sub_q%";
	}
	my $log_where_sql = join(" AND ", @log_where);

	my ($log_total) = $dbh->selectrow_array(
		"SELECT COUNT(*) FROM teliksandi_ea_events e WHERE $log_where_sql",
		undef, @log_bind
	);

	my @items_log;
	my @hid_list;
	my $sth_lg = $dbh->prepare(
		"SELECT e.historyid, e.userid, e.eprintid, e.revision, e.action_type, e.event_date, e.diff_source, ep.title "
		. "FROM teliksandi_ea_events e "
		. "LEFT JOIN eprint ep ON e.eprintid = ep.eprintid "
		. "WHERE $log_where_sql "
		. "ORDER BY e.event_date DESC, e.historyid DESC LIMIT $per_page OFFSET $offset"
	);
	$sth_lg->execute( @log_bind );
	while( my ($hid, $uid, $epid, $rev, $at, $dt, $ds, $title) = $sth_lg->fetchrow_array )
	{
		my $uinfo = $staff->{$uid} || { username => "user#$uid", name => "User #$uid" };
		push @hid_list, int($hid);
		push @items_log, {
			historyid   => int($hid),
			userid      => int($uid),
			editor_name => $uinfo->{name},
			username    => $uinfo->{username},
			eprintid    => int($epid),
			revision    => int($rev || 0),
			action_type => $at,
			event_date  => $dt,
			diff_source => $ds || "",
			title       => defined($title) ? $title : "(Item #$epid)",
			subjects    => [],
		};
	}
	$sth_lg->finish();

	if( @hid_list )
	{
		my %by_hid = map { $_->{historyid} => $_ } @items_log;
		my $hid_in = join(",", @hid_list);
		my $sth_ls = $dbh->prepare("SELECT historyid, subjectid, change_type FROM teliksandi_ea_subjects WHERE historyid IN ($hid_in)");
		$sth_ls->execute();
		while( my ($hid, $sid, $ct) = $sth_ls->fetchrow_array )
		{
			next unless $by_hid{$hid};
			push @{ $by_hid{$hid}->{subjects} }, {
				subjectid   => $sid,
				name        => $sub_names->{$sid} || $sid,
				change_type => $ct,
			};
		}
		$sth_ls->finish();
	}

	# 6. Filter options (Divisions + Date bounds + Staff list respecting role scope)
	my @divs;
	my $sth_dv = $dbh->prepare(
		"SELECT DISTINCT e.division_id, COALESCE(sn.name_name, e.division_id) AS dname "
		. "FROM teliksandi_ea_events e "
		. "LEFT JOIN subject_name_name sn ON e.division_id = sn.subjectid AND sn.pos = 0 "
		. "WHERE e.division_id <> '' ORDER BY dname"
	);
	$sth_dv->execute();
	while( my ($did, $dname) = $sth_dv->fetchrow_array )
	{
		push @divs, { id => $did, name => $dname || $did };
	}
	$sth_dv->finish();

	my ($min_d, $max_d) = $dbh->selectrow_array("SELECT MIN(event_date), MAX(event_date) FROM teliksandi_ea_events");

	my @staff_opts;
	for my $uid (sort { ($staff->{$a}{name} || "") cmp ($staff->{$b}{name} || "") } keys %$staff)
	{
		next if !$params{is_admin} && $params{viewer_uid} && int($uid) != int($params{viewer_uid});
		push @staff_opts, $staff->{$uid};
	}

	return {
		meta => {
			last_sync_at   => $state->{last_sync_at} || "",
			total_events   => int($state->{total_events} || 0),
			min_date       => $min_d || "",
			max_date       => $max_d || "",
			is_admin       => $params{is_admin} ? 1 : 0,
			viewer_uid     => int($params{viewer_uid} || 0),
			page           => $page,
			per_page       => $per_page,
			log_total      => int($log_total || 0),
		},
		summary => {
			subject_edits          => int($s_edits || 0),
			unique_items_subjected => int($u_items || 0),
			subject_assignments    => int($sub_assigns || 0),
			unique_subjects        => int($uniq_subs || 0),
			approves               => int($approves || 0),
			returns                => int($returns || 0),
			meta_edits             => int($m_edits || 0),
			active_editors         => int($act_ed || 0),
		},
		editors        => \@editors_out,
		trend          => \@trend,
		subject_map    => \@sub_map,
		items_log      => \@items_log,
		filter_options => {
			staff     => \@staff_opts,
			divisions => \@divs,
		},
	};
}

sub _csv_cell
{
	my( $val ) = @_;
	$val = "" unless defined $val;
	$val =~ s/[\r\n]+/ /g;
	if( $val =~ /^[=+\-@\t\r]/ )
	{
		$val = "'" . $val;
	}
	$val =~ s/"/""/g;
	return '"' . $val . '"';
}

sub export_csv
{
	my( $self, %params ) = @_;
	my $report = $params{report} || "subjects";
	my $dbh = $self->_dbh();
	my ($sub_names, $staff) = $self->_load_lookup_names( "subjects", "divisions" );
	my %f = $self->_build_filters( \%params );
	my $ev_where  = $f{ev_sql};
	my @ev_bind   = @{ $f{ev_bind} };
	my $sub_where = $f{sub_sql};
	my @sub_bind  = @{ $f{sub_bind} };

	my $sub_q = defined($params{subject_q}) ? $params{subject_q} : "";
	$sub_q =~ s/^\s+|\s+$//g;
	my $sub_q_sql = "";
	my @sub_q_bind = @sub_bind;
	if( $sub_q ne "" )
	{
		$sub_q_sql = " AND (s.subjectid LIKE ? OR sn.name_name LIKE ?)";
		push @sub_q_bind, "%$sub_q%", "%$sub_q%";
	}

	my @lines;
	if( $report eq "editors" )
	{
		push @lines, join(",", map { _csv_cell($_) } ("User ID", "Username", "Editor Name", "Role", "Unique Items Subjected", "Subject Edit Events", "Approved to Archive", "Returned to Inbox", "Other Metadata Edits", "Last Active"));
		my $sth = $dbh->prepare(
			"SELECT e.userid, "
			. "SUM(CASE WHEN e.action_type='subject_edit' THEN 1 ELSE 0 END) AS se, "
			. "COUNT(DISTINCT CASE WHEN e.action_type='subject_edit' THEN e.eprintid ELSE NULL END) AS ui, "
			. "SUM(CASE WHEN e.action_type='approve' THEN 1 ELSE 0 END) AS ap, "
			. "SUM(CASE WHEN e.action_type='return' THEN 1 ELSE 0 END) AS rt, "
			. "SUM(CASE WHEN e.action_type='meta_edit' THEN 1 ELSE 0 END) AS me, "
			. "MAX(e.event_date) AS la "
			. "FROM teliksandi_ea_events e WHERE $ev_where GROUP BY e.userid ORDER BY ui DESC, ap DESC"
		);
		$sth->execute(@ev_bind);
		while( my ($uid, $se, $ui, $ap, $rt, $me, $la) = $sth->fetchrow_array )
		{
			my $uinfo = $staff->{$uid} || { username => "user#$uid", name => "User #$uid", usertype => "editor" };
			push @lines, join(",", map { _csv_cell($_) } ($uid, $uinfo->{username}, $uinfo->{name}, $uinfo->{usertype}, int($ui||0), int($se||0), int($ap||0), int($rt||0), int($me||0), $la||""));
		}
		$sth->finish();
	}
	elsif( $report eq "items" )
	{
		push @lines, join(",", map { _csv_cell($_) } ("History ID", "Date", "Editor Name", "Username", "EPrint ID", "Revision", "Action Type", "Diff Source", "Subjects", "Title"));
		my $act_filter = $params{action_type} || "subject_edit";
		my @lw = ($ev_where);
		my @lb = @ev_bind;
		if( $act_filter =~ /^(subject_edit|approve|return|meta_edit|retire)$/ )
		{
			push @lw, "e.action_type = ?";
			push @lb, $act_filter;
		}
		my $lw_sql = join(" AND ", @lw);
		my $sth = $dbh->prepare(
			"SELECT e.historyid, e.event_date, e.userid, e.eprintid, e.revision, e.action_type, e.diff_source, ep.title, "
			. "GROUP_CONCAT(DISTINCT CONCAT(s.subjectid, ':', s.change_type) SEPARATOR '; ') AS subs "
			. "FROM teliksandi_ea_events e "
			. "LEFT JOIN eprint ep ON e.eprintid = ep.eprintid "
			. "LEFT JOIN teliksandi_ea_subjects s ON e.historyid = s.historyid "
			. "WHERE $lw_sql GROUP BY e.historyid ORDER BY e.event_date DESC, e.historyid DESC LIMIT 5000"
		);
		$sth->execute(@lb);
		while( my ($hid, $dt, $uid, $epid, $rev, $at, $ds, $title, $subs) = $sth->fetchrow_array )
		{
			my $uinfo = $staff->{$uid} || { username => "user#$uid", name => "User #$uid" };
			push @lines, join(",", map { _csv_cell($_) } ($hid, $dt, $uinfo->{name}, $uinfo->{username}, $epid, $rev, $at, $ds||"", $subs||"", $title||""));
		}
		$sth->finish();
	}
	else
	{
		push @lines, join(",", map { _csv_cell($_) } ("Editor Name", "Username", "Role", "Subject ID", "Subject Name", "Change Type", "Unique Items", "Total Subject Actions", "Last Date"));
		my $sth = $dbh->prepare(
			"SELECT s.userid, s.subjectid, s.change_type, COUNT(*) AS ac, COUNT(DISTINCT s.eprintid) AS uc, MAX(s.event_date) AS ld "
			. "FROM teliksandi_ea_subjects s "
			. "JOIN user u ON s.userid = u.userid "
			. ($sub_q ne "" ? "LEFT JOIN subject_name_name sn ON s.subjectid = sn.subjectid AND sn.pos = 0 " : "")
			. "WHERE $sub_where $sub_q_sql "
			. "GROUP BY s.userid, s.subjectid, s.change_type ORDER BY uc DESC, ac DESC LIMIT 5000"
		);
		$sth->execute(@sub_q_bind);
		while( my ($uid, $sid, $ct, $ac, $uc, $ld) = $sth->fetchrow_array )
		{
			my $uinfo = $staff->{$uid} || { username => "user#$uid", name => "User #$uid", usertype => "editor" };
			push @lines, join(",", map { _csv_cell($_) } ($uinfo->{name}, $uinfo->{username}, $uinfo->{usertype}, $sid, ($sub_names->{$sid}||$sid), $ct, int($uc||0), int($ac||0), $ld||""));
		}
		$sth->finish();
	}

	return "\x{FEFF}" . join("\r\n", @lines) . "\r\n";
}

1;
