module MkResume
  class PdfTypesetter
    def strategy_list
      [
        MarkdownTypesetStrategy.name
      ]
    end

    def handler section_txt
      strategy_nm = find_strategy(section_txt)
      strategy = Object::const_get(strategy_nm).new
      strategy.handler
    end

    def find_strategy section_txt
      matching_strategy = self.strategy_list.reduce([]) {|result, strategy_nm|
        strategy = Object::const_get(strategy_nm).new
        result << strategy_nm if strategy.can_handle?(section_txt)
        result
      }

      validate_search_result(matching_strategy)
    end

    def validate_search_result matching_strategy
      if matching_strategy.size == 0
        return DefaultTypesetStrategy.name
      end
      if matching_strategy.size > 1
        raise TypesetStrategyFindError.new("found more than one typeset strategy to handle given section text!")
      end
      matching_strategy.first
    end
  end

  class TypesetStrategyFindError < StandardError; end

  module TypesetStrategy
    def can_handle? section_txt
      raise "Not implemented"
    end

    def handler
      raise "Not implemented"
    end
  end

  class DefaultTypesetStrategy
    include TypesetStrategy

    def can_handle? section_txt
      true
    end

    def handler
      lambda {|section_nm, section_txt, opts|
        section_txt.split("\n")[0..4].each.with_index do |text, idx|
          opts[:doc_writer].write_text(
            opts[:doc],
            text,
            opts[:formatting_config].send(section_nm, idx)
          )
        end
        opts[:layout_arranger].v_space(opts[:doc], 14.5)
      }
    end
  end

  class MarkdownTypesetStrategy
    include TypesetStrategy

    def can_handle? section_txt
      section_txt.split("\n").first.to_s.match(/^markdown.*$/)
    end

    def handler
      lambda {|section_nm, section_txt, opts|
        render_document(strip_marker(section_txt), opts, title: section_nm)
      }
    end

    # "markdown" 마커 줄을 뺀 본문을 돌려준다
    def strip_marker(src)
      src.split("\n")[1..-1].to_a.join("\n")
    end

    # title이 있으면 섹션 헤딩(가로줄 + 자동 제목)을 먼저 그린다
    def render_document(content, opts, title: nil)
      require_relative './markdown_parser'

      nodes = MkResume::MarkdownParser.new.parse(content)

      unless title.nil?
        opts[:doc_writer].write_heading(
          opts[:doc],
          title,
          opts[:formatting_config].send("markdown", :heading)
        )
      end

      # 문서 첫 노드의 h 레벨 기준으로 그룹화
      groups = group_by_h(nodes)

      # 각 그룹 렌더링 (그룹 사이에 큰 간격)
      groups.each_with_index do |group, idx|
        render_nodes(group, opts)
        opts[:layout_arranger].v_space(opts[:doc], 10) if idx < groups.size - 1
      end

      opts[:layout_arranger].v_space(opts[:doc], 10)
    end

    private

    def group_by_h(nodes)
      return [nodes] if nodes.empty?

      # 첫 번째 헤딩 타입을 그룹 구분 기준으로 사용
      separator_type = nodes.find { |n| heading?(n) }&.fetch(:type)
      return [nodes] unless separator_type  # 헤딩이 없으면 전체를 하나의 그룹으로

      groups = []
      group_now = []

      nodes.each do |node|
        if node[:type] == separator_type && !group_now.empty?
          groups << group_now
          group_now = [node]
        else
          group_now << node
        end
      end

      groups << group_now if not group_now.empty?
      groups
    end

    def heading?(node)
      node[:type].to_s.match?(/^h[1-6]$/)
    end

    # list_depth는 소스의 공백 수가 아니라 트리에서 list_item을 몇 번 거쳐 내려왔는지로 센다
    # list_item 아래로 내려갈 때만 1을 더하고, 헤딩의 자식은 0부터 다시 센다
    def render_nodes(nodes, opts, list_depth = 0)
      nodes.each do |node|
        type = node[:type]
        list_item = type == :list_item

        style = opts[:formatting_config].style_for(type, list_depth: list_item ? list_depth : nil)
        if style.nil?
          warn "WARNING: No markdown style for node_type=#{type}"
          style = opts[:formatting_config].style_for(:text)
        end

        if list_item
          opts[:doc_writer].write_list_item(opts[:doc], style[:bullet], node[:content], style)
        else
          opts[:doc_writer].write_text(opts[:doc], node[:content], style)
        end

        next if node[:children].empty?

        child_depth =
          if list_item then list_depth + 1
          elsif heading?(node) then 0
          else list_depth
          end
        render_nodes(node[:children], opts, child_depth)
      end
    end
  end
end
