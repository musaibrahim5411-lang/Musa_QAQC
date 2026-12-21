# Culvert QA/QC - bring the result back into ICM (User Action).
# Reads qa_status.csv from a QA_out folder and, in the network open in ICM:
#   user_text_9  = status (OK / Check / Issue)
#   user_text_10 = flags (first 255 characters)
#   user_text_11 = review decision, user_text_12 = review comment, user_text_13 = action taken
#                  (from review.csv, if found next to qa_status.csv or in the ICM export folder above it)
#   A culvert marked Resolved in the report gets status OK (user_text_9 = 'OK (resolved)') and is not selected.
# then selects the culverts with status Issue (and Check, if you answer Yes).
# Run it on the model network (not a results network) so the texts can be saved; commit afterwards.

require 'csv'
net = WSApplication.current_network
path = (WSApplication.file_dialog(true, 'csv', 'qa_status.csv from the QA_out folder', 'qa_status.csv', false, false) rescue nil)
if path.nil? || !File.exist?(path)
  puts 'No qa_status.csv chosen.'
  return
end

st = {}
CSV.foreach(path, headers: true) { |r| st[r['id']] = [r['status'], r['flags'].to_s] }
rv = {}
rvf = [File.join(File.dirname(path), 'review.csv'), File.join(File.dirname(File.dirname(path)), 'review.csv')].find { |f| File.exist?(f) }
if rvf
  CSV.foreach(rvf, headers: true, encoding: 'bom|utf-8') { |r| rv[r['id']] = [r['decision'].to_s, r['comment'].to_s, %w[1 yes true].include?(r['resolved'].to_s.strip.downcase), r['action'].to_s] if r['id'] }
end
nm = ->(l) { a = l['asset_id'].to_s.strip; a.empty? ? "#{l['us_node_id']}.#{l['link_suffix']}" : a }
cul = net.row_objects('hw_conduit').select { |l| l['conduit_type'].to_s =~ /culv/i }

with_check = (WSApplication.message_box('Select the "Check" culverts too (as well as "Issue")?', 'YesNo', '?', false) == 'Yes') rescue false

count = Hash.new(0); missing = []
net.clear_selection
net.transaction_begin
begin
  cul.each do |l|
    s = st[nm[l]]
    if s.nil?
      missing << nm[l]
      next
    end
    d = rv[nm[l]]
    stat = (d && d[2]) ? 'OK' : s[0]
    l['user_text_9'] = (d && d[2]) ? 'OK (resolved)' : s[0]
    l['user_text_10'] = s[1][0, 255]
    if d
      l['user_text_11'] = d[0]
      l['user_text_12'] = d[1][0, 255]
      l['user_text_13'] = d[3][0, 255]
      count['reviewed'] += 1
      count['resolved'] += 1 if d[2]
    end
    l.write
    count[stat] += 1
    l.selected = true if stat == 'Issue' || (with_check && stat == 'Check')
  end
  net.transaction_commit
rescue => e
  net.transaction_rollback
  puts "ERROR: #{e.message} (nothing changed)"
  return
end

msg = "Tagged: Issue #{count['Issue']} | Check #{count['Check']} | OK #{count['OK']}\n" \
      "user_text_9 = status, user_text_10 = flags.\n" +
      (rvf ? "Review: #{count['reviewed']} decisions (#{count['resolved']} resolved -> OK) -> user_text_11 / 12 / 13 (#{File.basename(File.dirname(rvf))}\\review.csv).\n" : "No review.csv found (export it from the report).\n") +
      "Selected: Issue#{with_check ? ' + Check' : ''}.\n" +
      (missing.empty? ? '' : "Not in the QA file: #{missing.size} (#{missing.first(10).join(', ')})\n") +
      'Commit the network to keep the texts.'
puts msg
WSApplication.message_box(msg, 'OK', 'Information', false) rescue nil
