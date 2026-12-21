# ============================================================================
# Musa QA/QC - one-click export from InfoWorks ICM (v1.3, tool 1.8)
# ============================================================================
# Exports culverts, mesh level zones, 2D bridges, results and hydrographs
# to <export folder>/<network-or-run-name>/, then opens Musa QA/QC
# with that folder pre-filled.
#
# Paths are found on their own: Install.bat records where Musa QA/QC and the
# export folder are (in %LOCALAPPDATA%\Musa_QAQC\tool_dir.txt and
# export_dir.txt). Defaults: C:/Musa_QAQC and C:/Musa_QAQC_Export.
# ICMExchange.exe is taken from the ICM you are running.
#
# How to use:
#   1. Open your ICM network (base editable, or Results with simulation loaded)
#   2. ICM: Network - Ruby Script window  ->  paste  ->  F5
#   3. Musa QA/QC opens automatically with the folder loaded.
#
# No data leaves your PC. Everything is written locally.
# ============================================================================

CFG_DIR = "#{ENV['LOCALAPPDATA'].to_s.gsub('\\', '/')}/Musa_QAQC"
cfg = ->(f) { (File.read("#{CFG_DIR}/#{f}").strip.gsub('\\', '/').chomp('/') rescue '') }

# Musa QA/QC folder: recorded by Install.bat, else the folder this script sits in
# (when run from <tool>/ICM as a User Action), else C:/Musa_QAQC.
here = (File.expand_path('..', File.dirname(File.expand_path(__FILE__))) rescue '')
TOOL_DIR = [cfg['tool_dir.txt'], here, 'C:/Musa_QAQC'].find { |d|
  !d.to_s.empty? && File.exist?("#{d}/Culvert_QA.pyw") } || 'C:/Musa_QAQC'

# Export folder: recorded by Install.bat, else C:/Musa_QAQC_Export,
# else Documents/Musa_QAQC_Export when C:/ cannot be written.
ROOT = [cfg['export_dir.txt'], 'C:/Musa_QAQC_Export',
        "#{ENV['USERPROFILE'].to_s.gsub('\\', '/')}/Documents/Musa_QAQC_Export"].find { |d|
  next false if d.to_s.empty?
  begin
    Dir.mkdir(d) unless Dir.exist?(d)
    t = "#{d}/.write_test"; File.write(t, 'x'); File.delete(t); true
  rescue
    false
  end
} || 'C:/Musa_QAQC_Export'

PY_CANDS = ["#{TOOL_DIR}/python/pythonw.exe",   # bundled Python (Musa QA/QC 1.8)
            (File.read("#{TOOL_DIR}/pythonw_path.txt").strip rescue nil),
            'C:/Program Files/ArcGIS/Pro/bin/Python/envs/arcgispro-py3/pythonw.exe',
            "#{ENV['LOCALAPPDATA'].to_s.gsub('\\', '/')}/Programs/ArcGIS/Pro/bin/Python/envs/arcgispro-py3/pythonw.exe"].compact
PYTHONW = PY_CANDS.find { |p| File.exist?(p) }

net = WSApplication.current_network
mo = (net.model_object rescue nil)
name = mo ? "#{mo.name}_#{mo.id}" : 'network'
name = name.gsub(/[^0-9A-Za-z_\- ]/, '_').strip
OUT = "#{ROOT}/#{name}"
[ROOT, OUT].each { |d| Dir.mkdir(d) unless Dir.exist?(d) }

nm = ->(l) { a = l['asset_id'].to_s.strip; a.empty? ? "#{l['us_node_id']}.#{l['link_suffix']}" : a }
cul = net.row_objects('hw_conduit').select { |l| l['conduit_type'].to_s =~ /culv/i }

# ----------------------------------------------------------- culverts.csv
File.open("#{OUT}/culverts.csv", 'w') do |f|
  f.puts 'id,us_node,ds_node,shape,width_mm,height_mm,barrels,us_inv,ds_inv,length,pts'
  cul.each do |l|
    f.puts [nm[l], l['us_node_id'], l['ds_node_id'], l['shape'],
            l['conduit_width'], l['conduit_height'], l['number_of_barrels'],
            l['us_invert'], l['ds_invert'], l['conduit_length'],
            l['point_array'].map { |v| v.round(3) }.join(' ')].join(',')
  end
end

# --------------------------------------------------------------- zones.csv
zones = (net.row_objects('hw_mesh_level_zone') rescue [])
File.open("#{OUT}/zones.csv", 'w') do |f|
  f.puts 'id,type,raise,level,pts,elev'
  zones.each do |z|
    s = z['level_sections']
    pts = (0...s.size).map { |i| "#{s[i]['X'].round(3)} #{s[i]['Y'].round(3)}" }.join(' ')
    elev = (0...s.size).map { |i|
      e = (s[i]['elevation'] rescue 0).to_f
      e.finite? && e.abs < 1e6 ? e.round(3) : 0
    }.join(' ')
    f.puts "#{z['polygon_id'].to_s.gsub(',', ' ')},#{z['level_type']},#{z['raise_by']},#{z['level']},#{pts},#{elev}"
  end
end

# ------------------------------------------- 2d_zones.csv (map outline only)
z2 = (net.row_objects('hw_2d_zone') rescue [])
File.delete("#{OUT}/2d_zones.csv") if File.exist?("#{OUT}/2d_zones.csv")
n2 = 0
unless z2.empty?
  File.open("#{OUT}/2d_zones.csv", 'w') do |f|
    f.puts 'id,pts'
    z2.each do |z|
      b = (z['boundary_array'] rescue nil)
      next if b.nil? || b.size < 6
      f.puts "#{z.id.to_s.gsub(',', ' ')},#{b.map { |v| v.round(3) }.join(' ')}"
      n2 += 1
    end
  end
end

# -------------------------------- results (only if simulation is loaded)
results = false
begin
  cul.first.result('max_us_flow') if cul.first
  results = true
rescue
end
%w[culvert_results.csv culvert_hydrographs.csv].each do |f|
  File.delete("#{OUT}/#{f}") if File.exist?("#{OUT}/#{f}")
end

dt = 0
if results
  File.open("#{OUT}/culvert_results.csv", 'w') do |f|
    f.puts 'id,us_inv,ds_inv,max_us_depth,max_ds_depth,max_us_flow,max_ds_flow,' \
           'max_us_vel,max_ds_vel,max_surcharge,max_us_wl,max_ds_wl'

    # Max water LEVEL at the culvert's US / DS node = max_depnod, used as is.
    # In ICM 'depnod' is the node water level (not a depth). For Connect 2D nodes
    # it comes from the 2D mesh. Do NOT add chamber_floor: Connect 2D nodes have no
    # real chamber, and adding it doubles the level (checked on 100 Yr CC_255:
    # invert 524.57 gave 1049.03).
    nwl = ->(id) {
      n = net.row_object('hw_node', id)
      n ? (n.result('max_depnod') rescue nil) : nil
    }

    cul.each do |l|
      v = %w[us_depth ds_depth us_flow ds_flow us_vel ds_vel surcharge].map { |k|
        (l.result("max_#{k}") rescue nil)
      }
      v += [nwl[l['us_node_id']], nwl[l['ds_node_id']]]
      f.puts ([nm[l], l['us_invert'], l['ds_invert']] +
              v.map { |x| x ? x.round(3) : '' }).join(',')
    end
  end

  # Gauge timestep: use the actual timeline of the hydrograph values.
  # gauge_results() returns one value per gauge timestep. Pair with the
  # matching timestep list so a results multiplier != 1 is respected.
  gts = nil
  [:list_gauge_timesteps, :list_timesteps].each do |m|
    begin
      gts = net.send(m)
      break if gts && gts.respond_to?(:size) && gts.size > 1
    rescue
    end
  end

  if gts && gts.size > 1
    d = (gts[1] - gts[0]).abs.to_f
    # ICM timestamps come either in seconds or in days (DateTime difference)
    dt = d < 1 ? (d * 86400).round(3) : d.round(3)
  end

  File.open("#{OUT}/culvert_hydrographs.csv", 'w') do |f|
    f.puts 'id,dir,dt_s,values'
    cul.each do |l|
      [['IN', 'us_flow'], ['OUT', 'ds_flow']].each do |d, k|
        vals = (l.gauge_results(k) rescue [])
        # Fall back: derive dt from the number of values vs the run duration
        if dt == 0 && vals.size > 1 && gts && gts.size > 1
          total = (gts[-1] - gts[0]).abs.to_f
          total = total * 86400 if total < gts.size
          dt = (total / (vals.size - 1)).round(3) if total > 0
        end
        f.puts "#{nm[l]},#{d},#{dt}," + vals.map { |x| x.round(4) }.join(' ')
      end
    end
  end
end

# ------------- 2D bridges: X Y Z(bed of opening) opening(height) per vertex
bridges = (net.row_objects('hw_2d_bridge') rescue [])
File.delete("#{OUT}/bridges.csv") if File.exist?("#{OUT}/bridges.csv")
unless bridges.empty?
  File.open("#{OUT}/bridges.csv", 'w') do |f|
    f.puts 'id,ls_id,length,max_q,min_q,pts'
    bridges.each do |b|
      s = b['sections']
      pts = (0...s.size).map { |i|
        "#{s[i]['X'].round(3)} #{s[i]['Y'].round(3)} #{s[i]['Z'].round(3)} #{s[i]['opening'].round(3)}"
      }.join(' ')
      mq = results ? (b.result('max_ls_flow').round(4) rescue '') : ''
      nq = results ? (b.result('minls_flow').round(4) rescue '') : ''
      f.puts [b.id, b['linear_structure_id'], b['length'].to_f.round(2), mq, nq, pts].join(',')
    end
  end
end

# --- 2D max results for bridge water levels (optional, via ICMExchange) ---
exported_2d = false
if results && !bridges.empty? && mo && mo.type == 'Sim'
  ask = (WSApplication.message_box(
    "Export the 2D max results for the bridge water levels?\n" \
    "(ICMExchange, about 1-2 minutes, about 1 GB in #{OUT}/_2d)",
    'YesNo', '?', false) rescue 'No')
  if ask == 'Yes'
    # ICMExchange.exe of the ICM that is running this script; else the newest installed one.
    exe = cfg['icm_exchange.txt']
    if exe.empty? || !File.exist?(exe)
      run = (`powershell -NoProfile -Command "(Get-Process -Id #{Process.pid}).Path"`.strip.gsub('\\', '/') rescue '')
      exe = run.empty? ? '' : "#{File.dirname(run)}/ICMExchange.exe"
    end
    if exe.empty? || !File.exist?(exe)
      exe = Dir.glob(['C:/Program Files/Autodesk/*/ICMExchange.exe', 'C:/Program Files/Innovyze/*/ICMExchange.exe'])
               .max_by { |p| p[/(20\d\d)/, 1].to_i } || ''
    end
    d2 = "#{OUT}/_2d"
    Dir.mkdir(d2) unless Dir.exist?(d2)
    rb2 = "#{d2}/export_2d.rb"
    File.write(rb2,
      "db = WSApplication.open\n" \
      "sim = db.model_object_from_type_and_id('Sim', #{mo.id})\n" \
      "sim.results_GIS_export('SHP', 'Max', { 'Tables' => ['_2DElements'] }, " \
        "'#{d2.gsub('/', '\\\\')}')\nputs 'DONE'\n")
    if File.exist?(exe)
      puts 'Exporting 2D max results (ICMExchange)...'
      system(%Q{cmd /c ""#{exe.gsub('/', '\\')}" "#{rb2.gsub('/', '\\')}" > "#{d2.gsub('/', '\\')}\\export_log.txt" 2>&1"})
      exported_2d = File.read("#{d2}/export_log.txt").include?('DONE') rescue false
      puts(exported_2d ? '2D max results exported.' : "2D export did not finish: see #{d2}/export_log.txt")
    else
      puts "ICMExchange.exe not found. Put its full path in #{CFG_DIR}/icm_exchange.txt and run again."
    end
  end
end

# ---------------------------------------------------------- summary
puts ''
puts '==========================================================='
puts 'Musa QA/QC export complete'
puts '==========================================================='
puts "Culverts:         #{cul.size}"
puts "Bridges (2D):     #{bridges.size}"
puts "Mesh level zones: #{zones.size}"
puts "2D zones:         #{n2}"
puts "Results:          #{results ? "yes (gauge dt #{dt} s)" : 'no (editable network)'}"
puts "2D max results:   #{exported_2d ? 'yes' : 'no'}"
puts ''
puts "Folder:  #{OUT}"
puts ''

# ---------------------------------------------------------- launch Musa QA/QC
# Standalone build (Musa_QAQC.exe) first, then the Python version (Culvert_QA.pyw).
exe = "#{TOOL_DIR}/Musa_QAQC.exe"
gui = "#{TOOL_DIR}/Culvert_QA.pyw"
if File.exist?(exe)
  system('cmd', '/c', 'start', '', exe.gsub('/', '\\'), '--input', OUT.gsub('/', '\\'))
  puts 'Musa QA/QC window opened.'
elsif File.exist?(gui) && PYTHONW
  system('cmd', '/c', 'start', '', PYTHONW.gsub('/', '\\'), gui.gsub('/', '\\'), '--input', OUT.gsub('/', '\\'))
  puts 'Musa QA/QC window opened.'
else
  puts "Musa QA/QC not found (looked in #{TOOL_DIR}). Run Install.bat again, or put the Musa QA/QC folder path in #{CFG_DIR}/tool_dir.txt."
end
