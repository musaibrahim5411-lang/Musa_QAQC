# ============================================================================
# Musa QA/QC — one-click export from InfoWorks ICM
# ============================================================================
# Exports culverts, mesh level zones (with vertex levels for Specify zones),
# 2D bridges, and (if a Results network is open) max results + hydrographs
# and (optionally) the 2D max results for bridge water levels.
#
# Output: C:/Musa_QAQC_Export/<network-or-run-name>/
#
# How to use:
#   1. Open your ICM network (base editable, or Results with simulation loaded)
#   2. ICM:  Network ▸ Ruby Script window  →  paste this script  →  F5
#   3. Launch Musa QA/QC, click "Browse", pick the exported folder
#
# Culverts: conduits whose conduit_type contains "culv".
#           A culvert with no asset_id is named <us node>.<suffix>.
# Bridges:  hw_2d_bridge (2D linear-structure bridges).
#
# No data leaves your PC. Everything is written locally.
# ============================================================================

ROOT = 'C:/Musa_QAQC_Export'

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

  ts = net.list_timesteps
  dt = ts.size > 1 ? (ts[1] - ts[0]).abs.to_f : 0
  dt = (dt * 86400).round(3) if dt > 0 && dt < 1

  File.open("#{OUT}/culvert_hydrographs.csv", 'w') do |f|
    f.puts 'id,dir,dt_s,values'
    cul.each do |l|
      [['IN', 'us_flow'], ['OUT', 'ds_flow']].each do |d, k|
        f.puts "#{nm[l]},#{d},#{dt}," +
               "#{l.gauge_results(k).map { |x| x.round(4) }.join(' ')}"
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
    # Edit this to your ICMExchange path if different (check your ICM install folder)
    exe = 'C:/Program Files/Autodesk/InfoWorks ICM Ultimate 2027/ICMExchange.exe'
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
      puts "ICMExchange not found at: #{exe}"
      puts '  (bridge water levels skipped — edit the exe path at the top of the 2D export block)'
    end
  end
end

# ---------------------------------------------------------- done
puts ''
puts '==========================================================='
puts 'Musa QA/QC export complete'
puts '==========================================================='
puts "Culverts:         #{cul.size}"
puts "Bridges (2D):     #{bridges.size}"
puts "Mesh level zones: #{zones.size}"
puts "Results:          #{results ? "yes (timestep #{dt} s)" : 'no (editable network)'}"
puts "2D max results:   #{exported_2d ? 'yes' : 'no'}"
puts ''
puts "Folder:  #{OUT}"
puts ''
puts 'Next: open Musa QA/QC and click Browse → pick that folder.'
