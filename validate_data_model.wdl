version 1.1

workflow validate_data_model {
    input {
        Map[String, File] table_files
        String model_url
        String workspace_name
        String workspace_namespace
        String project_id
        Boolean overwrite = false
        Boolean import_tables = false
        Boolean check_bucket_paths = true
        Int? hash_id_nchar
    }

    call validate {
        input: table_files = table_files,
               model_url = model_url,
               hash_id_nchar = hash_id_nchar,
               workspace_name = workspace_name,
               workspace_namespace = workspace_namespace,
               project_id = project_id,
               overwrite = overwrite,
               import_tables = import_tables,
               check_bucket_paths = check_bucket_paths
    }

    output {
        File validation_report = validate.validation_report
        Array[File]? tables = validate.tables
    }

     meta {
          author: "Stephanie Gogarten"
          email: "sdmorris@uw.edu"
    }
}

task validate {
    input {
        Map[String, File] table_files
        String model_url
        String workspace_name
        String workspace_namespace
        String project_id
        Boolean overwrite
        Boolean import_tables
        Boolean check_bucket_paths
        Int hash_id_nchar = 16
    }

    command <<<
        set -e
        export GOOGLE_PROJECT=~{project_id}
        export GCLOUD_SDK_PATH=/usr
        Rscript /usr/local/anvil-util-workflows/validate_data_model.R \
            --table_files ~{write_map(table_files)} \
            --model_file ~{model_url} \
            --workspace_name ~{workspace_name} \
            --workspace_namespace ~{workspace_namespace} \
            --stop_on_fail --use_existing_tables \
            ~{true='' false='--skip_bucket_paths' check_bucket_paths} \
            --hash_id_nchar ~{hash_id_nchar}
        if [[ "~{import_tables}" == "true" ]]
        then
          Rscript /usr/local/anvil-util-workflows/data_table_import.R \
            --table_files output_tables.tsv \
            --model_file ~{model_url} ~{true="--overwrite" false="" overwrite} \
            --workspace_name ~{workspace_name} \
            --workspace_namespace ~{workspace_namespace}
        fi
    >>>

    output {
        File validation_report = "data_model_validation.html"
        Array[File]? tables = glob("output_*_table.tsv")
    }

    runtime {
        #docker: "uwgac/anvil-util-workflows:0.9.0"
        docker: "us-docker.pkg.dev/primed-cc/anvil-util-workflows/anvil-util-workflows:0.9.0"
        disks: "local-disk 16 SSD"
    }
}
