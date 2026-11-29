require_relative "../../lib/mk_resume/document_writer"

describe MkResume::DocumentWriter do
  RSpec.configure do |config|
    config.filter_run_when_matching(focus: true)
    config.example_status_persistence_file_path = 'spec/pass_fail_history'
  end

  it "각 섹션 내용을 적은 파일을 읽어올 수 있다" do
    dw = MkResume::DocumentWriter.new
    dw.read_sections(%W[.. .. spec  data src])
    expect(dw.sections.keys.size).not_to be(0)
  end

  context "헤딩 생성 시 자동으로 포맷팅한다" do
    dw = MkResume::DocumentWriter.new

    it "_로 구분되지 않은 경우 헤딩용 제목을 섹션 파일명으로부터 만들 수 있다" do
      expect(dw.capitalize(:portfolio)).to eq("Portfolio")
    end

    it "_로 구분된 경우 헤딩용 제목을 섹션 파일명으로부터 만들 수 있다" do
      expect(dw.capitalize(:side_project)).to eq("Side Project")
    end
  end

  context "텍스트 형식이 어떤지 판단할 수 있다" do
    it "링크 텍스트가 없는 경우" do
      dw = MkResume::DocumentWriter.new
      txt_type_1 = dw.find_txt_type "sample text"
      expect(txt_type_1[:simple_text]).to eq(true)
    end

    it "링크 텍스트만 있는 경우" do
      dw = MkResume::DocumentWriter.new
      txt_type_2 = dw.find_txt_type "[url_txt](url)"
      expect(txt_type_2[:only_link]).to eq(true)
    end

    it "링크 텍스트와 일반 텍스트 둘 다 있는 경우" do
      dw = MkResume::DocumentWriter.new
      txt_type_3 = dw.find_txt_type "blah [url_txt](url) clah"
      expect(txt_type_3[:text_link_combined]).to eq(true)
    end

    it "여러 개의 링크만 있는 경우" do
      dw = MkResume::DocumentWriter.new
      txt_type_4 = dw.find_txt_type "[첫번째](url1)[두번째](url2)"
      expect(txt_type_4[:only_link]).to eq(true)
    end

    it "여러 개의 링크와 일반 텍스트가 섞여 있는 경우" do
      dw = MkResume::DocumentWriter.new
      txt_type_5 = dw.find_txt_type "텍스트 [링크1](url1) 중간 [링크2](url2) 끝"
      expect(txt_type_5[:text_link_combined]).to eq(true)
    end
  end

  context "링크 텍스트 포함 여부에 따라 링크를 자동으로 포맷팅한다" do
    it "링크 텍스트가 없을 경우 text를 따로 포맷팅하지 않고, prawn#text를 호출한다" do
      dw = MkResume::DocumentWriter.new
      fake_doc = FakePrawn.new

      dw.write_text(fake_doc, "sample text")
      expect(fake_doc.txt_args).to eq(["sample text"])
      expect(fake_doc.method_calls[:text]).to eq(1)
      fake_doc.clear
    end

    it "링크 텍스트만 있을 경우 마크업이 그대로 찍히지 않도록 write_formatted_text를 호출한다" do
      dw = MkResume::DocumentWriter.new
      fake_doc = FakePrawn.new

      link_txt = "[url_txt](url)"
      dw.write_text(fake_doc, link_txt)
      expect(fake_doc.txt_args).to eq([dw.wrap_link_n_txt(link_txt)])
      expect(fake_doc.method_calls[:formatted_text]).to eq(1)
      expect(fake_doc.method_calls[:text]).to eq(0)
      fake_doc.clear
    end

    it "스타일 전용 키는 Prawn에 넘기지 않는다" do
      dw = MkResume::DocumentWriter.new
      prawn_opts, layout = dw.split_style(size: 9, bullet: "•", indent_pt: 10, line_spacing_pt: 2)
      expect(prawn_opts).to eq(size: 9)
      expect(layout).to eq(bullet: "•", indent_pt: 10, line_spacing_pt: 2)
    end

    it "링크 텍스트와 일반 텍스트가 모두 있을 경우 링크 형식과 그렇지 않은 형식을 따로 구분한다" do
      dw = MkResume::DocumentWriter.new
      link_n_txt = "blah [url_txt](url)"
      expect(dw.wrap_link_n_txt link_n_txt)
        .to eq([
                 { text: "blah ", leading: 6 },
                 { text: "url_txt", leading: 6, styles: [:underline], color: "888888", link: "url" }
               ])
    end

    it "링크 텍스트와 일반 텍스트가 모두 있을 경우 write_formatted_text를 호출한다" do
      dw = MkResume::DocumentWriter.new
      fake_doc = FakePrawn.new

      link_n_txt = "blah [url_txt](url)"
      dw.write_text(fake_doc, link_n_txt)
      expect(fake_doc.txt_args).to eq([dw.wrap_link_n_txt(link_n_txt)])
      expect(fake_doc.method_calls[:formatted_text]).to eq(1)
      fake_doc.clear
    end

    it "여러 개의 링크를 가질 경우 모든 링크를 pdf로 변환할 수 있다" do
      dw = MkResume::DocumentWriter.new
      fake_doc = FakePrawn.new

      link_n_txt = "blah [url_txt](url) asdf [another_url_txt](another_url)"
      dw.write_text(fake_doc, link_n_txt)

      expect(dw.wrap_link_n_txt(link_n_txt))
        .to eq(
              [
                { text: "blah ", leading: 6 },
                { text: "url_txt", leading: 6, styles: [:underline], color: "888888", link: "url" },
                { text: " asdf ", leading: 6 },
                { text: "another_url_txt", leading: 6, styles: [:underline], color: "888888", link: "another_url" },
              ]
            )
      expect(fake_doc.method_calls[:formatted_text]).to eq(1)
      fake_doc.clear
    end

    it "여러 개의 링크가 연속으로 있을 경우에도 모든 링크를 변환할 수 있다" do
      dw = MkResume::DocumentWriter.new
      link_n_txt = "[첫번째](url1)[두번째](url2)"

      expect(dw.wrap_link_n_txt(link_n_txt))
        .to eq(
              [
                { text: "첫번째", leading: 6, styles: [:underline], color: "888888", link: "url1" },
                { text: "두번째", leading: 6, styles: [:underline], color: "888888", link: "url2" },
              ]
            )
    end

    it "링크로 시작하고 일반 텍스트로 끝나는 경우" do
      dw = MkResume::DocumentWriter.new
      link_n_txt = "[링크](url) 뒤에 텍스트"

      expect(dw.wrap_link_n_txt(link_n_txt))
        .to eq(
              [
                { text: "링크", leading: 6, styles: [:underline], color: "888888", link: "url" },
                { text: " 뒤에 텍스트", leading: 6 },
              ]
            )
    end

    it "일반 텍스트로 시작하고 링크로 끝나는 경우" do
      dw = MkResume::DocumentWriter.new
      link_n_txt = "앞에 텍스트 [링크](url)"

      expect(dw.wrap_link_n_txt(link_n_txt))
        .to eq(
              [
                { text: "앞에 텍스트 ", leading: 6 },
                { text: "링크", leading: 6, styles: [:underline], color: "888888", link: "url" },
              ]
            )
    end
  end

  class FakePrawn
    attr_reader :txt_args, :method_calls

    def initialize
      @txt_args = []
      @method_calls = Hash.new(0)
    end

    def stroke_horizontal_rule; end
    def move_down point; end
    def text(txt, options)
      @txt_args << txt
      @method_calls[:text] = @method_calls[:text] + 1
    end
    def formatted_text(txts, options)
      @txt_args << txts
      @method_calls[:formatted_text] = @method_calls[:formatted_text] + 1
    end
    def clear
      @txt_args.clear
      @method_calls.clear
    end
  end
end

