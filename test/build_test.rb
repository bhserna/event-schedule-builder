# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "open3"
require "tmpdir"

class BuildTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  FIXTURE = File.join(__dir__, "fixtures", "program.xlsx")

  def test_generates_a_versioned_service_worker_for_the_site_resources
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      build(dir)

      dist = File.join(dir, "dist")
      worker_path = File.join(dist, "sw.js")
      first_worker = File.read(worker_path)
      %w[index.html styles.css day-picker.js activity-filter.js saved-at.js offline.js].each do |path|
        assert File.file?(File.join(dist, path)), "Missing #{path} in dist"
        assert_includes first_worker, path
      end
      html = File.read(File.join(dist, "index.html"))
      assert_includes html, 'src="offline.js"'
      assert_includes html, 'src="saved-at.js"'
      assert_match(/<time datetime="[^"<>]+Z" data-saved-at>[^<>]+ UTC<\/time>/, html)

      build(dir)
      assert_equal first_worker, File.read(worker_path)

      File.open(File.join(dir, "assets", "styles.css"), "a") { |file| file.puts "/* An asset changed */" }
      build(dir)
      refute_equal first_worker, File.read(worker_path)
    end
  end

  def test_uses_the_configured_title_in_the_heading_and_browser_tab_without_a_separate_brand
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      config = File.join(dir, "config", "program.rb")
      File.write(config, File.read(config).sub('program.title "Programa de la Ultreya"', 'program.title "Talleres & charlas"'))
      build(dir)

      html = File.read(File.join(dir, "dist", "index.html"))
      assert_includes html, "<title>Talleres &amp; charlas</title>"
      assert_includes html, "<h1>Talleres &amp; charlas</h1>"
      refute_includes html, "Ultreyapp"
    end
  end

  def test_translates_the_interface_but_not_the_program_content
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      config = File.join(dir, "config", "program.rb")
      File.write(config, File.read(config).sub('program.title "Programa de la Ultreya"', 'program.locale "en"'))
      workbook = File.join(dir, "program.xlsx")
      FileUtils.cp(FIXTURE, workbook)
      saved_at = Time.utc(2026, 11, 15, 2, 16)
      File.utime(saved_at, saved_at, workbook)
      build(dir, input: workbook)

      html = File.read(File.join(dir, "dist", "index.html"))
      assert_includes html, '<html lang="en">'
      assert_includes html, "<title>Schedule</title>"
      assert_includes html, 'aria-label="Activity type"'
      assert_includes html, "Available offline"
      assert_includes html, "November 15, 2026, 02:16 UTC"
      assert_equal ["", "All activities"], filter_options(html).first
      assert_includes html, "Domingo 15"
      assert_includes html, "Acto de prueba"
    end
  end

  def test_rejects_a_locale_without_translations
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      config = File.join(dir, "config", "program.rb")
      File.write(config, File.read(config).sub('program.title "Programa de la Ultreya"', 'program.locale "fr"'))

      _, error, status = Open3.capture3(File.join(dir, "bin", "build"), FIXTURE)
      refute status.success?
      assert_includes error, 'No hay traducciones para el idioma "fr"'
    end
  end

  def test_uses_the_schema_names_in_the_filter_and_keeps_the_activity_tones
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      build(dir)

      html = File.read(File.join(dir, "dist", "index.html"))
      assert_equal [
        ["", "Todo"], ["Actividades previas", "Actividades previas"], ["Preparaciones", "Preparaciones"], ["Actos", "Actos"]
      ], filter_options(html)
      assert_includes html, '<li class="activity" data-activity-type="Preparaciones" data-tone="blue">'
      assert_includes html, '<li class="activity" data-activity-type="Actividades previas" data-tone="amber">'
      assert_includes html, '<li class="activity" data-activity-type="Actos">'
    end
  end

  def test_filters_a_new_type_with_a_shared_name_and_reuses_configured_tones
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      config = File.join(dir, "config", "program.rb")
      File.write(config, File.read(config).gsub(/schema\("(?:Preparaciones|Actividades previas)"/, 'schema("Talleres prácticos"'))
      build(dir)

      html = File.read(File.join(dir, "dist", "index.html"))
      assert_equal [["", "Todo"], ["Talleres prácticos", "Talleres prácticos"], ["Actos", "Actos"]], filter_options(html)
      assert_includes html, '<li class="activity" data-activity-type="Talleres prácticos" data-tone="blue">'
      assert_includes html, '<li class="activity" data-activity-type="Talleres prácticos" data-tone="amber">'
      assert_includes html, '<span class="activity__meta">Talleres prácticos</span>'
    end
  end

  def test_puts_the_metadata_and_title_inside_the_clickable_summary
    Dir.mktmpdir do |dir|
      copy_build_to(dir)
      build(dir)

      html = File.read(File.join(dir, "dist", "index.html"))
      refute_includes html, "<table"
      assert_includes html, '<ul class="activity-list" role="list">'
      summaries = html.scan(%r{<summary class="activity__heading">\s*<span class="activity__meta">([^<]+)</span>\s*<span class="activity__title">([^<]+)</span>\s*</summary>})
      assert_equal [
        ["Actividades previas", "Revisión de prueba"],
        ["09:15 · #1 · Preparaciones", "Preparar el escenario"],
        ["10:00 · #1", "Acto de prueba"]
      ], summaries
      assert_includes html, "<dd>Pista de prueba</dd>"
    end
  end

  private

  def copy_build_to(dir)
    %w[bin config lib templates assets].each { |path| FileUtils.cp_r(File.join(ROOT, path), dir) }
  end

  def filter_options(html)
    html.scan(/<option value="([^"]*)">([^<]*)<\/option>/)
  end

  def build(dir, input: FIXTURE)
    _, error, status = Open3.capture3(File.join(dir, "bin", "build"), input)
    assert status.success?, error
  end
end
