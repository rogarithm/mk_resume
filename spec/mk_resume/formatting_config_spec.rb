require_relative "../../lib/mk_resume/formatting_config"

describe MkResume::FormattingConfig do
  RSpec.configure do |config|
    config.filter_run_when_matching(focus: true)
    config.example_status_persistence_file_path = 'spec/pass_fail_history'
  end

  let(:config) { MkResume::FormattingConfig.new }

  it "깊이를 주지 않으면 노드 타입 기본값을 돌려준다" do
    expect(config.style_for(:list_item)).to eq(MkResume::FormattingConfig::BASE[:list_item])
  end

  it "리스트 깊이별 덮어쓰기를 타입 기본값에 병합한다" do
    base = MkResume::FormattingConfig::BASE[:list_item]

    depth0 = config.style_for(:list_item, list_depth: 0)
    depth1 = config.style_for(:list_item, list_depth: 1)
    depth2 = config.style_for(:list_item, list_depth: 2)

    expect(depth0).to include(size: 9.5, bullet: "•", indent_pt: 0, leading: base[:leading])
    expect(depth1).to include(size: 9, bullet: "–", indent_pt: 10, leading: base[:leading])
    expect(depth2).to include(size: 8.5, bullet: "·", indent_pt: 20, color: "555555")
  end

  it "덮어쓰기 표보다 깊으면 마지막 값을 쓴다" do
    last = MkResume::FormattingConfig::LIST_DEPTH_OVERRIDES.last
    expect(config.style_for(:list_item, list_depth: 10)).to include(last)
  end

  it "반환한 스타일을 고쳐도 기본값은 바뀌지 않는다" do
    config.style_for(:text)[:size] = 100
    expect(config.style_for(:text)[:size]).not_to eq(100)
  end

  it ":text 기본 스타일이 있다" do
    expect(config.markdown(:text)).not_to be_nil
  end

  it "헤딩은 위계에 따라 크기가 줄어든다" do
    sizes = %i[h1 h2 h3 h4].map { |h| config.style_for(h)[:size] }
    expect(sizes).to eq(sizes.sort.reverse)
    expect(config.style_for(:h2)).to include(style: :bold, rule_above: true)
  end
end
