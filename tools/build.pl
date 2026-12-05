#!/usr/bin/env perl
# Antsloppic site builder. No dependencies beyond core Perl.
#
#   perl tools/build.pl          build src/ into dist/
#
# src/pages/<name>.html     -> dist/<name>/index.html   (URL /<name>/; index -> /, 404 -> 404.html)
# src/posts/<slug>.html     -> dist/blog/<slug>/index.html   (URL /blog/<slug>/; listed on /blog/)
# src/styles/*.css          -> dist/assets/site.css    (concatenated in filename order)
# src/scripts/*.js          -> dist/assets/site.js     (concatenated in filename order)
# src/assets/**             -> dist/assets/**          (copied as is)
# also: sitemap.xml, robots.txt, feed.xml (RSS), site.webmanifest, and per-page
# canonical / Open Graph / Twitter / JSON-LD tags. The domain is $SITE below.
#
# Templates live in src/templates/. {{KEY}} inserts a value, {{> name}} inserts
# src/templates/partials/<name>.html. An unknown key is a build error.
# Source files start with meta lines shaped exactly like <!--KEY: value-->.
# Write every URL relative to the site root; pages in subfolders are fixed up.
use strict; use warnings; use utf8;
use File::Basename qw(dirname);
use File::Path qw(make_path remove_tree);
use File::Find qw(find);
use File::Copy qw(copy);
use Cwd qw(abs_path);
use JSON::PP;
use Digest::SHA ();

my $ROOT = dirname(dirname(abs_path($0)));
my $SRC  = "$ROOT/src";
my $OUT  = "$ROOT/dist";
my $TPL  = "$SRC/templates";

# Where every order, buy, try and subscribe link goes. Opens in a new tab.
my $FULFILMENT = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';
my @NAV = qw(products regions pricing policy blog);

binmode STDOUT, ':utf8';

# ---------- helpers ----------
sub slurp { my $p = shift; local $/; open my $f, '<:utf8', $p or die "$p: $!\n"; <$f> }
sub spew {
  my ($p, $s) = @_;
  make_path(dirname($p));
  open my $o, '>:utf8', $p or die "$p: $!\n"; print $o $s; close $o;
}
sub meta {
  my $s = shift; my %m;
  while ($s =~ /^<!--(\w+): (.*?)-->$/mg) { $m{$1} = $2 }
  $s =~ s/^<!--\w+: .*?-->\n//mg; $s =~ s/\A\n+//;
  return (\%m, $s);
}
sub esc { my $s = shift // ''; $s =~ s/&(?!\w+;|#)/&amp;/g; $s =~ s/"/&quot;/g; $s =~ s/</&lt;/g; $s }

my %partial;
sub render {
  my ($tpl, $v, $where) = @_;
  $tpl =~ s{\{\{> ([\w-]+)\}\}}{
    my $name = $1;
    $partial{$name} //= slurp("$TPL/partials/$name.html") =~ s/\n\z//r;
    render($partial{$name}, $v, "partial $name")
  }ge;
  $tpl =~ s{\{\{(\w+)\}\}}{
    my $k = $1; exists $v->{$k} ? $v->{$k} // '' : die "Unknown {{$k}} in $where\n"
  }ge;
  return $tpl;
}

my @MON   = qw(Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec);
my @MONTH = qw(January February March April May June July August September October November December);
sub dates {
  my ($y, $mo, $d) = $_[0] =~ /^(\d{4})-(\d\d)-(\d\d)$/ or die "Bad DATE '$_[0]'\n";
  return ("$MON[$mo-1] " . ($d+0) . ", $y", "$MONTH[$mo-1] " . ($d+0) . ", $y");
}
sub slugify { lc(shift) =~ s/[^a-z0-9]+/-/gr =~ s/^-|-$//gr }

# Every [data-order] link points at fulfilment and opens in a new tab.
sub orders {
  my $html = shift;
  $html =~ s{<a\b([^>]*\bdata-order="[^"]*"[^>]*)>}{
    my $a = $1;
    my $set = qq{ href="$FULFILMENT" target="_blank" rel="noopener"};
    $a =~ s/\s(?:target|rel)="[^"]*"//g;
    $a = $set . $a unless $a =~ s/\shref="[^"]*"/$set/;
    "<a$a>"
  }ge;
  return $html;
}

# ---------- URLs ----------
# Sources link to site files relative to the root: products.html, blog/x.html,
# assets/ill/x.svg. Public URLs have no .html and no trailing slash:
#   index.html -> /    products.html -> /products    blog/x.html -> /blog/x
# Pages are written as <path>.html (dist/products.html, dist/blog/x.html), which
# Cloudflare Pages serves at the extensionless URL. dist/blog.html and the
# dist/blog/ folder coexist; the folder has no index.html, so /blog is the page.
# Every internal href/src becomes root-absolute, which works at any depth.
sub clean_path {
  my $p = shift =~ s{^/}{}r;
  return "/$p" unless $p =~ s/\.html$//;
  $p =~ s{(?:^|/)index$}{};
  return "/$p";
}
sub out_file { my $c = clean_path(shift); $c eq '/' ? 'index.html' : substr($c, 1) . '.html' }
sub links {
  my ($html, $origin) = @_;   # $origin: '' in pages, the site URL in the feed
  $html =~ s{\b(href|src)="(?![a-z][a-z0-9+.-]*:|#)([^"#?]+)([^"]*)"}{$1="$origin@{[clean_path($2)]}$3"}g;
  return $html;
}

# ---------- SEO ----------
# Canonical URLs, Open Graph / Twitter cards, JSON-LD, sitemap, feed, robots.
my $SITE    = 'https://antsloppic.com';
my $NAME    = 'Antsloppic';
my $TAGLINE = 'Sovereign cloud for everything, everywhere, under everyone.';
my $LOCALE  = 'en_GB';
my $json    = JSON::PP->new->canonical;
my @sitemap;   # [path, lastmod]

sub url_for { $SITE . clean_path(shift) }
sub og_image {
  my $slug = shift;
  return $slug && -f "$SRC/assets/og/$slug.png" ? "$SITE/assets/og/$slug.png" : "$SITE/assets/og/default.png";
}
sub plain { my $s = shift // ''; $s =~ s/<[^>]+>//g; $s =~ s/&amp;/&/g; $s =~ s/&quot;/"/g; $s =~ s/&#39;|&rsquo;/'/g; $s =~ s/\s+/ /g; $s =~ s/^ | $//g; $s }

my %ORG = ('@type' => 'Organization', '@id' => "$SITE/#organization", name => $NAME, url => "$SITE/",
           description => $TAGLINE,
           logo => { '@type' => 'ImageObject', url => "$SITE/assets/icons/icon-512.png", width => 512, height => 512 });
my %WEBSITE = ('@type' => 'WebSite', '@id' => "$SITE/#website", name => $NAME, url => "$SITE/",
               description => $TAGLINE, inLanguage => 'en', publisher => { '@id' => "$SITE/#organization" });

# Everything that goes in <head> for search engines and link previews.
sub seo {
  my (%o) = @_;
  my $url   = url_for($o{path});
  my $title = plain($o{title}) =~ s/\s*\\\s*\Q$NAME\E$//r;   # "Pricing \ Antsloppic" -> "Pricing"
  my $desc  = plain($o{desc});
  my $image = $o{image} // og_image();
  my $alt   = "$NAME: $title";
  my @head;
  if ($o{noindex}) {
    push @head, '<meta name="robots" content="noindex">';
  } else {
    push @head, qq{<link rel="canonical" href="$url">},
                '<meta name="robots" content="index, follow, max-image-preview:large">';
    push @sitemap, [$o{path}, $o{modified}];
  }
  my @og = (['og:site_name', $NAME], ['og:locale', $LOCALE], ['og:type', $o{type} // 'website'],
            ['og:title', $title], ['og:description', $desc], ($o{noindex} ? () : ['og:url', $url]),
            ['og:image', $image], ['og:image:width', 1200], ['og:image:height', 630], ['og:image:alt', $alt]);
  push @og, ['article:published_time', "$o{published}T09:00:00Z"], ['article:modified_time', "$o{published}T09:00:00Z"],
            ['article:section', $o{section}] if $o{published};
  push @head, map { qq{<meta property="$_->[0]" content="} . esc($_->[1]) . '">' } @og;
  push @head, map { qq{<meta name="$_->[0]" content="} . esc($_->[1]) . '">' }
    ['twitter:card', 'summary_large_image'], ['twitter:title', $title], ['twitter:description', $desc],
    ['twitter:image', $image], ['twitter:image:alt', $alt];

  my %webpage = ('@type' => $o{pagetype} // 'WebPage', '@id' => "$url#webpage", url => $url, name => $title,
                 description => $desc, inLanguage => 'en', isPartOf => { '@id' => "$SITE/#website" },
                 primaryImageOfPage => { '@type' => 'ImageObject', url => $image, width => 1200, height => 630 });
  my @graph = (\%ORG, \%WEBSITE, \%webpage);
  if ($o{crumbs}) {
    my $i = 0;
    push @graph, { '@type' => 'BreadcrumbList', '@id' => "$url#breadcrumb",
      itemListElement => [ map { { '@type' => 'ListItem', position => ++$i, name => $_->[0], item => url_for($_->[1]) } } @{$o{crumbs}} ] };
    $webpage{breadcrumb} = { '@id' => "$url#breadcrumb" };
  }
  push @graph, @{$o{schema} // []};
  my $ld = $json->encode({ '@context' => 'https://schema.org', '@graph' => \@graph }) =~ s{</}{<\\/}gr;
  push @head, qq{<script type="application/ld+json">\n$ld</script>} unless $o{noindex};
  return join "\n", @head;
}

# FAQPage data from a page's <details><summary>Q</summary><p>A</p></details> list.
sub faq_schema {
  my ($html, $url) = @_;
  my @qa;
  while ($html =~ m{<details>\s*<summary>(.*?)</summary>\s*(.*?)</details>}sg) { push @qa, [plain($1), plain($2)] }
  return () unless @qa;
  return { '@type' => 'FAQPage', '@id' => "$url#faq", mainEntity => [
    map { { '@type' => 'Question', name => $_->[0], acceptedAnswer => { '@type' => 'Answer', text => $_->[1] } } } @qa ] };
}

my $layout = slurp("$TPL/layout.html");
sub page {
  my ($m, $content, $where, %o) = @_;
  for (qw(TITLE DESC)) { die "$where: missing $_ meta\n" unless defined $m->{$_} }
  $m->{CUR} //= q(none);
  die "$where: CUR must be one of @NAV\n" unless grep { $_ eq $m->{CUR} } @NAV, 'none';
  my %v = (TITLE => $m->{TITLE}, DESC => esc($m->{DESC}), CONTENT => $content,
           SEO => seo(%o, title => $m->{TITLE}, desc => $m->{DESC}, noindex => $m->{NOINDEX}));
  $v{"CUR_$_"} = $m->{CUR} eq $_ ? ' aria-current="page"' : '' for @NAV;
  return links(orders(render($layout, \%v, $where)), '');
}

# ---------- clean ----------
remove_tree($OUT);
make_path("$OUT/assets");

# ---------- assets ----------
find({ no_chdir => 1, wanted => sub {
  return unless -f;
  my $to = $OUT . '/assets' . substr($_, length("$SRC/assets"));
  make_path(dirname($to)); copy($_, $to) or die "copy $_: $!\n";
} }, "$SRC/assets");

sub bundle {
  my ($dir, $ext) = @_;
  my @files = sort glob "$dir/*.$ext" or die "No .$ext files in $dir\n";
  return join "\n", map { my $n = s#.*/##r; "/* ===== $n ===== */\n" . (slurp($_) =~ s/\s*\z/\n/r) } @files;
}
spew("$OUT/assets/site.css", "/* Built from src/styles/ by tools/build.pl. Do not edit. */\n\n" . bundle("$SRC/styles", 'css'));
spew("$OUT/assets/site.js",  "/* Built from src/scripts/ by tools/build.pl. Do not edit. */\n\n" . bundle("$SRC/scripts", 'js'));

# ---------- posts ----------
my @posts;
for my $file (glob "$SRC/posts/*.html") {
  my ($slug) = $file =~ m#/([a-z0-9-]+)\.html$# or die "$file: slugs are lowercase-with-dashes\n";
  my ($m, $body) = meta(slurp($file));
  for (qw(TITLE CAT DATE AUTHOR LEDE)) { die "posts/$slug: missing $_\n" unless defined $m->{$_} }
  @$m{qw(SLUG BODY CATSLUG HREF)} = ($slug, $body, slugify($m->{CAT}), "blog/$slug.html");
  @$m{qw(SHORT LONG)} = dates($m->{DATE});
  push @posts, $m;
}
@posts = sort { $b->{DATE} cmp $a->{DATE} || $a->{SLUG} cmp $b->{SLUG} } @posts;

sub tile {
  my ($p, $class) = @_;
  return '' unless $p->{TILE};
  my ($src, $colour, $alt) = split /\|/, $p->{TILE};
  return render('{{> tile}}', { TILE_SRC => $src, TILE_COLOUR => $colour, TILE_ALT => esc($alt), TILE_CLASS => $class, TILE_SLUG => $p->{SLUG} }, "posts/$p->{SLUG} tile");
}

my $post_tpl = slurp("$TPL/post.html");
for my $i (0 .. $#posts) {
  my $p = $posts[$i];
  my %pick; my @rel = grep { $_ != $i && !$pick{$_}++ } map { ($i + $_) % @posts } 1 .. 3;
  my $art = tile($p, 'post-head__art');
  my $content = render($post_tpl, {
    %$p, ART => $art, HEAD_MOD => $art ? ' post-head--art' : '',
    RELATED => join('', map { render('{{> post-related-item}}', $posts[$_], 'related') . "\n" } @rel) =~ s/\n\z//r,
  }, "posts/$p->{SLUG}");
  my $url = url_for($p->{HREF});
  my $words = () = plain($p->{BODY}) =~ /\S+/g;
  my $article = {
    '@type' => 'BlogPosting', '@id' => "$url#article", headline => plain($p->{TITLE}), description => plain($p->{LEDE}),
    url => $url, mainEntityOfPage => { '@id' => "$url#webpage" }, image => og_image($p->{SLUG}),
    datePublished => "$p->{DATE}T09:00:00Z", dateModified => "$p->{DATE}T09:00:00Z",
    author => { '@type' => 'Organization', name => plain($p->{AUTHOR}), url => "$SITE/" },
    publisher => { '@id' => "$SITE/#organization" }, isPartOf => { '@id' => url_for('blog.html') . '#blog' },
    articleSection => $p->{CAT}, wordCount => $words, inLanguage => 'en',
  };
  spew("$OUT/" . out_file($p->{HREF}), page({ TITLE => length(plain($p->{TITLE})) > 50 ? $p->{TITLE} : "$p->{TITLE} \\ $NAME", DESC => $p->{LEDE}, CUR => 'blog' }, $content, "posts/$p->{SLUG}",
    path => $p->{HREF}, type => 'article', image => og_image($p->{SLUG}), published => $p->{DATE},
    modified => $p->{DATE}, section => $p->{CAT}, schema => [$article],
    crumbs => [['Home', 'index.html'], ['Blog', 'blog.html'], [plain($p->{TITLE}), $p->{HREF}]]));
}

# ---------- pages ----------
my @redirects = (['/index', '/'], ['/index.html', '/']);
# A page's .html address and its trailing-slash address both 301 to the clean URL.
sub old_urls { my $c = clean_path(shift); (["$c.html", $c], ["$c/", $c]) }
my %seen; my @cats = sort grep { !$seen{$_}++ } map { $_->{CAT} } @posts;
my %blog = (
  BLOG_LEAD  => @posts ? render('{{> blog-lead}}', { %{$posts[0]}, ART => tile($posts[0], 'blog-lead__art') }, 'blog lead') : '',
  BLOG_CHIPS => join("\n", map { render('{{> blog-chip}}', $_, 'chip') }
                  { CAT => 'All', CATSLUG => 'all', PRESSED => 'true' },
                  map { { CAT => $_, CATSLUG => slugify($_), PRESSED => 'false' } } @cats),
  BLOG_ROWS  => join("\n", map { render('{{> blog-row}}', $_, 'blog row') } @posts[1 .. $#posts]),
);

for my $file (sort glob "$SRC/pages/*.html") {
  my ($name) = $file =~ m#/([\w-]+)\.html$#;
  my ($m, $body) = meta(slurp($file));
  # Page bodies may use the blog lists and the catalog counts (products: "N services shown").
  my $svc = () = $body =~ /<li class="svc"/g;
  my $rest = (1412 - $svc) =~ s/(\d)(?=(\d{3})+$)/$1,/gr;   # 1412 matches the hero and 51-products-filter.js
  my $content = render($body, { %blog, SVC_COUNT => $svc, SVC_REST => $rest }, "pages/$name");
  my $path = "$name.html"; my $url = url_for($path);
  my $label = plain($m->{TITLE}) =~ s/\s*\\.*$//r;
  my %o = (path => $path, schema => [faq_schema($content, $url)]);
  $o{crumbs} = [['Home', 'index.html'], [$label, $path]] unless $name eq 'index';
  if ($name eq 'blog') {
    $o{modified} = $posts[0]{DATE} if @posts;
    $o{pagetype} = 'CollectionPage';
    push @{$o{schema}}, { '@type' => 'Blog', '@id' => "$url#blog", name => "$NAME blog", url => $url,
      description => plain($m->{DESC}), publisher => { '@id' => "$SITE/#organization" }, inLanguage => 'en',
      blogPost => [ map { { '@id' => url_for($_->{HREF}) . '#article' } } @posts ] };
  }
  # Error pages keep their file name: hosts look for /404.html.
  spew("$OUT/" . ($m->{NOINDEX} ? $path : out_file($path)), page($m, $content, "pages/$name", %o));
  push @redirects, old_urls($path) unless $m->{NOINDEX} || $name eq 'index';
}
push @redirects, map { old_urls($_->{HREF}) } @posts;

# ---------- sitemap, robots, feed, manifest ----------
spew("$OUT/sitemap.xml", join '', qq{<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n},
  (map { "  <url><loc>" . url_for($_->[0]) . "</loc>" . ($_->[1] ? "<lastmod>$_->[1]</lastmod>" : '') . "</url>\n" }
   sort { clean_path($a->[0]) cmp clean_path($b->[0]) } @sitemap),
  "</urlset>\n");

spew("$OUT/robots.txt", <<"TXT");
# Antsloppic welcomes crawlers from all six jurisdictions.
# Crawlers from mars-olympus-1 should allow 22 minutes per request.
User-agent: *
Allow: /

Sitemap: $SITE/sitemap.xml
TXT

sub rfc822 {
  my ($y, $mo, $d) = split /-/, shift;
  require Time::Local; my @t = gmtime(Time::Local::timegm(0, 0, 9, $d, $mo - 1, $y));
  return sprintf '%s, %02d %s %d 09:00:00 GMT', (qw(Sun Mon Tue Wed Thu Fri Sat))[$t[6]], $d, $MON[$mo-1], $y;
}
sub xml { my $s = shift // ''; $s =~ s/&/&amp;/g; $s =~ s/</&lt;/g; $s =~ s/>/&gt;/g; $s }
my $items = join '', map {
  my $u = url_for($_->{HREF});
  my $body = links($_->{BODY}, $SITE) =~ s/]]>/]]&gt;/gr;
  "  <item>\n    <title>" . xml(plain($_->{TITLE})) . "</title>\n    <link>$u</link>\n    <guid isPermaLink=\"true\">$u</guid>\n"
  . "    <pubDate>" . rfc822($_->{DATE}) . "</pubDate>\n    <category>" . xml($_->{CAT}) . "</category>\n"
  . "    <dc:creator>" . xml(plain($_->{AUTHOR})) . "</dc:creator>\n"
  . "    <description>" . xml(plain($_->{LEDE})) . "</description>\n    <content:encoded><![CDATA[$body]]></content:encoded>\n  </item>\n"
} @posts;
spew("$OUT/feed.xml", <<"XML");
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:content="http://purl.org/rss/1.0/modules/content/" xmlns:dc="http://purl.org/dc/elements/1.1/">
<channel>
  <title>$NAME blog</title>
  <link>@{[url_for("blog.html")]}</link>
  <atom:link href="$SITE/feed.xml" rel="self" type="application/rss+xml"/>
  <description>Announcements, research, policy and postmortems from $NAME, published simultaneously in six jurisdictions.</description>
  <language>en</language>
  <image><url>$SITE/assets/icons/icon-192.png</url><title>$NAME blog</title><link>@{[url_for("blog.html")]}</link></image>
@{[ @posts ? "  <lastBuildDate>" . rfc822($posts[0]{DATE}) . "</lastBuildDate>\n" : '' ]}$items</channel>
</rss>
XML

spew("$OUT/site.webmanifest", $json->encode({
  name => $NAME, short_name => $NAME, description => $TAGLINE, start_url => '/', display => 'browser',
  background_color => '#faf9f5', theme_color => '#faf9f5',
  icons => [ map { { src => "/assets/icons/icon-$_.png", sizes => "${_}x$_", type => 'image/png' } } 192, 512 ],
}));

# ---------- fingerprint assets ----------
# Every file in dist/assets/ gets a content hash in its name (site.css -> site.3f9a1c2b7e.css)
# and every reference to it is rewritten, so a changed file always gets a new URL and
# browsers and CDNs can cache assets forever. Root files (sitemap, feed, robots, manifest,
# pages) keep stable names. Leaves are hashed first, then CSS/JS after their references
# to leaves (fonts in CSS) are rewritten, so the hash covers the final contents.
my %fp;   # "assets/fonts/x.woff2" -> "assets/fonts/x.<hash>.woff2"
sub rewrite_refs {
  my ($text, $base) = @_;   # $base: the path prefix the text's references are relative to
  my %map = map { my ($k, $v) = ($_, $fp{$_}); s/^\Q$base\E// for $k, $v; ($k => $v) } grep { /^\Q$base\E/ } keys %fp;
  return $text unless %map;
  my $alt = join '|', map { quotemeta } sort { length $b <=> length $a } keys %map;
  $text =~ s{(?<![\w.-])($alt)(?![\w.-])}{$map{$1}}g;
  return $text;
}
sub fingerprint {
  my $rel = shift;
  my $data = do { local $/; open my $f, '<:raw', "$OUT/$rel" or die "$rel: $!\n"; <$f> };
  my $hash = substr(Digest::SHA::sha256_hex($data), 0, 10);
  (my $new = $rel) =~ s{(\.[^./]+)$}{.$hash$1} or die "$rel: no file extension\n";
  rename "$OUT/$rel", "$OUT/$new" or die "rename $rel: $!\n";
  $fp{$rel} = $new;
}
{
  my @assets;
  find({ no_chdir => 1, wanted => sub { push @assets, substr($_, length($OUT) + 1) if -f } }, "$OUT/assets");
  my @code = grep { /\.(?:css|js)$/ } @assets;
  fingerprint($_) for sort grep { !/\.(?:css|js)$/ } @assets;
  for my $rel (sort @code) {
    spew("$OUT/$rel", rewrite_refs(slurp("$OUT/$rel"), dirname($rel) . '/'));
    fingerprint($rel);
  }
  find({ no_chdir => 1, wanted => sub {
    return unless -f && /\.(?:html|xml|webmanifest)$/;
    spew($_, rewrite_refs(slurp($_), ''));
  } }, $OUT);
}

spew("$OUT/_headers", <<'TXT');
# Cache rules for hosts that read a _headers file (Netlify, Cloudflare Pages).
# Asset names carry a content hash, so they never change in place.
/assets/*
  Cache-Control: public, max-age=31536000, immutable
TXT

spew("$OUT/_redirects", join '', "# Redirects for hosts that read a _redirects file (Netlify, Cloudflare Pages).\n",
  "# /index goes home; .html and trailing-slash URLs go to the clean URL. Other hosts get the\n",
  "# same result from the fallback in src/scripts/05-clean-urls.js.\n",
  map { "$_->[0] $_->[1] 301\n" } @redirects);

# ---------- checks ----------
my (@err, @warn, $n, %title_of, %desc_of);
find({ no_chdir => 1, wanted => sub {
  return unless /\.html$/;
  my $file = $_; my $rel = substr($file, length($OUT) + 1); $n++;
  my $html = slurp($file);

  # SEO basics
  my $h1 = () = $html =~ /<h1\b/g;
  push @err, "$rel: has $h1 <h1> elements; use exactly one" unless $h1 == 1;
  push @err, "$rel: <img> without alt: $1" while $html =~ /(<img\b(?![^>]*\balt=)[^>]*>)/g;
  unless ($html =~ /<meta name="robots" content="noindex">/) {
    my ($t) = $html =~ m{<title>(.*?)</title>}; my ($d) = $html =~ m{<meta name="description" content="([^"]*)">};
    $t = plain($t); $d = plain($d);
    push @err, "$rel: same <title> as $title_of{$t}" if $title_of{$t}; $title_of{$t} //= $rel;
    push @err, "$rel: same description as $desc_of{$d}" if $desc_of{$d}; $desc_of{$d} //= $rel;
    push @warn, "$rel: title is " . length($t) . " characters; search results show about 60" if length $t > 65;
    push @warn, "$rel: description is " . length($d) . " characters; aim for 70-160" if length $d > 165 || length $d < 70;
    push @err, "$rel: no canonical link" unless $html =~ /<link rel="canonical"/;
  }
  # Links: internal URLs are root-absolute and clean: / is index.html, /x is x.html.
  my $exists = sub {
    my $p = shift;
    return -e "$OUT/index.html" if $p eq '/';
    $p .= '.html' unless $p =~ m{\.[a-z0-9]+$}i;
    return -e "$OUT$p";
  };
  while ($html =~ m{"\Q$SITE\E(/[^"#?]*)"}g) {
    push @err, "$rel: absolute URL to missing page or file $1" unless $exists->($1);
  }
  while ($html =~ m{\b(?:href|src)="([^"#?]*)[^"]*"}g) {
    my $url = $1;
    next if $url eq '' || $url =~ m{^[a-z][a-z0-9+.-]*:}i;
    push @err, "$rel: internal link $url should be root-absolute" unless $url =~ m{^/};
    push @err, "$rel: link $url still ends in .html" if $url =~ /\.html$/;
    push @err, "$rel: link $url has a trailing slash" if $url =~ m{./$};
    push @err, "$rel: broken link $url" unless $exists->($url);
  }
  while ($html =~ m{(<a\b[^>]*\Q$FULFILMENT\E[^>]*>)}g) {
    push @err, "$rel: fulfilment link without data-order: $1" unless $1 =~ /data-order=/;
  }
  push @err, "$rel: '$1' is spelled correctly; Clod names are Hiaku, Sonet, Opsu" while $html =~ /\b(Clod(?: [\d.]+)? (?:Magnum )?(?:Haiku|Sonnet|Opus))\b/g;
  push @err, "$rel: unrendered $1" while $html =~ /(\{\{[^}]*\}\})/g;
} }, $OUT);

print join("\n", 'Warnings:', map { "  $_" } @warn), "\n" if @warn;
die join("\n", 'Build checks failed:', map { "  $_" } @err) . "\n" if @err;
printf "Built %d pages (%d posts) into dist/. Checks passed.\n", $n, scalar @posts;
