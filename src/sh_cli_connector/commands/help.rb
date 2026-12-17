require "stringio"

require_relative "../request"

module Foobara
  module CommandConnectors
    class ShCliConnector < CommandConnector
      module Commands
        class Help < Command
          inputs request: Request

          result :string

          def execute
            print_usage

            if single_command_mode?
              print_command_description
              print_command_input_options
            else
              if valid_argument?
                if argument_is_command?
                  print_command_description
                  print_command_input_options
                end
              else
                print_available_actions
                print_available_commands if command_registry.all_transformed_command_classes.any?
              end

              print_global_options
            end

            output_string
          end

          def single_command_mode?
            command_connector.single_command_mode
          end

          def command_connector
            request.command_connector
          end

          def print_usage
            if argument
              if valid_argument?
                print_usage_for_argument
              else
                print_bad_argument_warning
                print_usage_without_argument
              end
            else
              print_usage_without_argument
            end

            "Usage: #{program_name}"
          end

          def print_bad_argument_warning
            output.puts
            output.puts "WARNING: Unexpected argument: #{argument}"
            output.puts
          end

          def print_usage_without_argument
            usage = if single_command_mode?
                      "[INPUTS]"
                    else
                      "[GLOBAL_OPTIONS] [ACTION] [COMMAND_OR_TYPE] [COMMAND_INPUTS]"
                    end

            output.puts "Usage: #{program_name} #{usage}"
          end

          def print_usage_for_argument
            usage = "Usage: #{program_name} [GLOBAL_OPTIONS] #{argument} "

            usage += case argument
                     when "run"
                       "COMMAND_NAME [COMMAND_INPUTS]"
                     when "describe", "manifest"
                       "COMMAND_OR_TYPE_NAME"
                     when "ping", "query_git_commit_info"
                       ""
                     when "help"
                       "[ACTION_OR_COMMAND]"
                     else
                       "[COMMAND_INPUTS]"
                     end

            output.puts usage
          end

          def output
            @output ||= StringIO.new
          end

          def program_name
            command_connector.program_name
          end

          def command_registry
            command_connector.command_registry
          end

          def argument
            request.argument
          end

          def valid_argument?
            argument && (argument_is_action? || argument_is_command?)
          end

          def argument_is_command?
            !!command_class
          end

          def command_class
            return @command_class if defined?(@command_class)

            @command_class = if single_command_mode?
                               command_registry.all_transformed_command_classes.first
                             else
                               argument && command_registry.transformed_command_from_name(argument)
                             end
          end

          def argument_is_action?
            known_actions.include?(argument)
          end

          # TODO: maybe move this up the hierarchy?
          def known_actions
            [
              "run",
              "describe",
              "manifest",
              "ping",
              "query_git_commit_info",
              "help"
            ]
          end

          def print_available_actions
            output.puts
            output.puts "Available actions (default is `run`):"
            output.puts
            output.puts "  #{known_actions.join(", ")}"
          end

          def print_available_commands
            output.puts
            output.puts "Available commands:"
            output.puts

            table = command_registry.all_transformed_command_classes.map do |command_class|
              ["  #{command_class.full_command_name}", command_class.description]
            end

            serializer = Serializers::CliTabularSerializer.new(indent: 2)

            output.puts serializer.serialize(table)
          end

          def print_global_options
            parser = request.globalish_parser.parser

            output.puts
            output.puts "Global options:"
            output.puts

            if verbose?
              output.puts parser.summarize
            else
              output.puts parser.summarize_without(verbose_globalish_options)
            end
          end

          def verbose_globalish_options
            [
              "output-format",
              "input-format",
              "stdin",
              "entity-depth",
              "atomic",
              "aggregate",
              "record-store"
            ]
          end

          def print_command_description
            description = command_class.description

            if description
              output.puts
              output.puts command_class.description
            end
          end

          def print_command_input_options
            output.puts
            output.puts single_command_mode? ? "Inputs:" : "Command inputs:"
            output.puts
            output.puts request.inputs_parser_for(command_class).parser.summarize
          end

          def output_string
            output.string
          end

          def globalish_options = request.globalish_options
          def verbose? = globalish_options[:verbose]
        end
      end
    end
  end
end
